extends Node2D
# ACAMPAMENTO DA FOGUEIRA: FASE DE DESCANSO ENTRE DOIS RESGATES.
#
# SEM INIMIGOS, SEM BAÚS, SEM ARMADILHAS E SEM PORTAL COM CONTAGEM. A VIDA DO
# GRIMALKIN VOLTA AO MÁXIMO SÓ POR A CENA SER NOVA (O Player NASCE COM 10).
#
# OS GATOS QUE APARECEM SÃO OS DE Estado.salvos_ids, NA ORDEM EM QUE FORAM
# SALVOS. CADA UM OCUPA UM ASSENTO (Marker2D FILHO DE Turma) E CONVERSA COM
# AS FALAS DE FalasFogueira.
#
# MODO DEBUG (SÓ RODANDO PELO EDITOR):
#   - CAMPO "Debug Quantidade" NO INSPETOR: -1 USA OS GATOS DE VERDADE;
#     DE 0 A 5 FINGE QUE ESSA QUANTIDADE FOI SALVA NA FLORESTA.
#   - TECLAS 0 A 5 DURANTE O JOGO: TROCAM A QUANTIDADE E RECARREGAM A CENA.
#     POR PADRÃO ENTRAM OS PRIMEIROS DA LISTA (TOMIL, PÊSSEGO, CINZA...).
#   - TECLA R: SORTEIA QUAIS GATOS ENTRAM, MANTENDO A QUANTIDADE. É O QUE
#     PERMITE TESTAR, POR EXEMPLO, O CINZA SEM O PÊSSEGO.
#   O JOGO EXPORTADO IGNORA TUDO ISSO.

@export_group("Gatinhos")
## CENA entidades/gatinho_fogueira.tscn.
@export var cena_gatinho: PackedScene
## RETRATO DO GRIMALKIN NAS FALAS DELE (O MESMO DA CONVERSA COM A ÍRIS).
@export var retrato_grimalkin: Texture2D

@export_group("Debug")
## -1 = GATOS REALMENTE SALVOS. 0 A 5 = SIMULA ESSA QUANTIDADE.
## SÓ VALE RODANDO PELO EDITOR.
@export_range(-1, 5) var debug_quantidade: int = -1

# QUANTIDADE ESCOLHIDA PELAS TECLAS. static PORQUE A CENA É RECARREGADA E
# UMA VARIÁVEL COMUM VOLTARIA A -1 JUNTO COM ELA.
static var _debug_por_tecla: int = -1
static var _debug_sortear: bool = false

@onready var assentos: Node2D = $Turma
@onready var fogueira: Node2D = $Fogueira
@onready var caixa = $CaixaDialogo

var _gatos: Array = []
# IDS DOS PERSONAGENS PRESENTES, PRAS FALAS "se_presente" / "se_ausente".
var _presentes: Array = []


func _ready() -> void:
	if _debug_ativo():
		var n := _debug_por_tecla if _debug_por_tecla >= 0 else debug_quantidade
		if n >= 0:
			_simular_resgate(n)
		_mostrar_aviso_debug()

	_posicionar_gatos()


func _process(_delta: float) -> void:
	var livre: bool = caixa.esta_livre()
	var perto = _gato_mais_perto()

	# SÓ O GATO MAIS PRÓXIMO MOSTRA O "E". COM DOIS GATOS LADO A LADO, DOIS
	# INDICADORES ACESOS NÃO DIRIAM COM QUEM A CONVERSA VAI ABRIR.
	for g in _gatos:
		g.mostrar_indicador(livre and g == perto)

	if perto and livre and Input.is_action_just_pressed("interagir"):
		var linhas := _falas_de(perto)
		perto.conversou = true
		caixa.iniciar(linhas)


func _unhandled_input(event: InputEvent) -> void:
	if not _debug_ativo():
		return
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return

	if tecla.keycode == KEY_R:
		_debug_sortear = true
		# SEM QUANTIDADE ESCOLHIDA AINDA, SORTEIA EM CIMA DE QUANTOS JÁ ESTÃO.
		if _debug_por_tecla < 0:
			_debug_por_tecla = Estado.salvos_ids.size()
	else:
		var n := -1
		if tecla.keycode >= KEY_0 and tecla.keycode <= KEY_5:
			n = tecla.keycode - KEY_0
		elif tecla.keycode >= KEY_KP_0 and tecla.keycode <= KEY_KP_5:
			n = tecla.keycode - KEY_KP_0
		if n < 0:
			return
		_debug_por_tecla = n
		_debug_sortear = false

	get_viewport().set_input_as_handled()
	get_tree().reload_current_scene()


# ──────────────────────────────────────────────── gatos

func _posicionar_gatos() -> void:
	var personagens := FalasFogueira.resolver(Estado.salvos_ids)
	var lugares := assentos.get_children()

	if personagens.size() > lugares.size():
		push_warning("Acampamento: %d gatos salvos e só %d assentos em Turma. Os excedentes não aparecem." % [personagens.size(), lugares.size()])

	for i in mini(personagens.size(), lugares.size()):
		var g = cena_gatinho.instantiate()
		assentos.add_child(g)
		g.configurar(personagens[i])
		g.global_position = lugares[i].global_position
		g.ajustar_lado(fogueira.global_position.x)
		_gatos.append(g)
		_presentes.append(personagens[i]["id"])


func _gato_mais_perto():
	var jogadores := get_tree().get_nodes_in_group("Player")
	if jogadores.is_empty():
		return null
	var p: Node2D = jogadores[0]
	var px: float = p.centro_x() if p.has_method("centro_x") else p.global_position.x
	var melhor = null
	var menor := INF
	for g in _gatos:
		if not g.jogador_perto():
			continue
		var d := absf(g.global_position.x - px)
		if d < menor:
			menor = d
			melhor = g
	return melhor


# ──────────────────────────────────────────────── falas

func _falas_de(gato) -> Array:
	var p: Dictionary = gato.personagem
	var fonte: Array = p["repetir"] if gato.conversou else p["falas"]
	var faltam: int = Estado.total_deixados()
	var linhas: Array = []

	for l in fonte:
		if not _condicao_ok(l, faltam):
			continue
		var texto: String = l["texto"].replace("{faltam}", FalasFogueira.por_extenso(faltam))
		match l.get("quem", "gato"):
			"grimalkin":
				linhas.append({"nome": "Grimalkin", "retrato": retrato_grimalkin, "texto": texto})
			"narracao":
				linhas.append({"narracao": true, "retrato": gato.retrato(), "texto": texto})
			_:
				linhas.append({"nome": p["nome"], "retrato": gato.retrato(), "texto": texto})
	return linhas


func _condicao_ok(l: Dictionary, faltam: int) -> bool:
	if l.has("se_presente") and not _presentes.has(l["se_presente"]):
		return false
	if l.has("se_ausente") and _presentes.has(l["se_ausente"]):
		return false
	if l.has("se_faltam"):
		var caso := "nenhum" if faltam == 0 else ("um" if faltam == 1 else "varios")
		if l["se_faltam"] != caso:
			return false
	return true


# ──────────────────────────────────────────────── debug

# "editor" SÓ EXISTE QUANDO O JOGO RODA PELO GODOT. NO JOGO EXPORTADO ESTA
# FUNÇÃO DEVOLVE false MESMO COM "EXPORTAR COM DEPURAÇÃO" MARCADO, ENTÃO AS
# TECLAS DE TESTE NUNCA CHEGAM A QUEM JOGA.
func _debug_ativo() -> bool:
	return OS.has_feature("editor")


# PREENCHE O Estado COMO SE A FLORESTA TIVESSE TERMINADO COM n GATOS SALVOS.
# OS DEIXADOS PRA TRÁS ENTRAM TAMBÉM, PRAS FALAS SOBRE QUEM FALTOU.
func _simular_resgate(n: int) -> void:
	var total := FalasFogueira.PERSONAGENS.size()
	n = clampi(n, 0, total)
	var ordem := range(total)
	if _debug_sortear:
		ordem.shuffle()
	Estado.salvos_ids.clear()
	for i in n:
		Estado.salvos_ids.append(FalasFogueira.PERSONAGENS[ordem[i]]["id"])
	Estado.deixados.clear()
	Estado.deixados.append(total - n)


func _mostrar_aviso_debug() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 20
	var rotulo := Label.new()
	rotulo.text = "DEBUG: %d gatos  (0-5 quantidade, R sorteia)" % Estado.salvos_ids.size()
	rotulo.position = Vector2(4, 194)
	rotulo.add_theme_font_override("font", load("res://fontes/m5x7.ttf"))
	rotulo.add_theme_font_size_override("font_size", 16)
	rotulo.add_theme_color_override("font_color", Color(1, 0.69, 0.24))
	rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo.add_theme_constant_override("outline_size", 4)
	camada.add_child(rotulo)
	add_child(camada)
