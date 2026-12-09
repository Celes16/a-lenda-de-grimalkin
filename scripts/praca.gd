extends Node2D
# PRAÇA DA IGREJA: CONTINUAÇÃO DO VILAREJO, SEM INIMIGOS. TODOS OS GATOS
# SALVOS ATÉ AQUI ESPERAM O GRIMALKIN NA FRENTE DA IGREJA DO VERMIS.
#
# ROTEIRO:
#   1. O GRIMALKIN ANDA PELA RUA (CASAS FECHADAS COM TÁBUAS, ROSTO DO VERMIS
#      NAS PORTAS). PERTO DA IGREJA A CONVERSA ABRE SOZINHA.
#   2. REUNIÃO: OS GATOS AGRADECEM (FalasPraca.REUNIAO).
#   3. FESTA: OS GATOS PULAM, SOBEM CORAÇÕES, OS LAMPIÕES ACENDEM, OS
#      ESTANDARTES DO VERMIS CAEM E A NOITE CLAREIA UM POUCO.
#   4. APOIO PRA SUBIDA (FalasPraca.DEPOIS).
#   5. LIVRE: E PERTO DE UM GATO ABRE A CONVERSA DELE. A SAÍDA (FIM DA RUA)
#      SÓ DESTRANCA AQUI.
# SEM NENHUM GATO SALVO, A PRAÇA FICA VAZIA, ESCURA E COM OS ESTANDARTES DE
# PÉ, E UMA NARRAÇÃO CURTA SUBSTITUI OS PASSOS 2 A 4.
#
# DEBUG (SÓ PELO EDITOR): "Debug Quantidade" NO INSPETOR FINGE QUE ESSA
# QUANTIDADE DE GATOS FOI SALVA (-1 USA OS GATOS DE VERDADE).

enum Etapa { esperando, reuniao, festa, depois, livre }

@export_group("Gatinhos")
## CENA entidades/gatinho_fogueira.tscn (O MESMO GATO SENTADO DA FOGUEIRA).
@export var cena_gatinho: PackedScene
@export var retrato_grimalkin: Texture2D
## A CONVERSA ABRE QUANDO O CENTRO DO GRIMALKIN PASSA DESTE X.
@export var x_gatilho: float = 560.0
## SEGUNDOS DE FESTA ENTRE AS DUAS PARTES DA CONVERSA.
@export var duracao_festa: float = 2.4

@export_group("Noite")
## COR DA NOITE DEPOIS DA FESTA (ANTES DELA, VALE A COR DO NÓ Noite).
@export var cor_depois: Color = Color(0.68, 0.66, 0.86)

@export_group("Debug")
@export_range(-1, 13) var debug_quantidade: int = -1

const TEX_CORACAO := preload("res://sprites/vilarejo/coracao.png")
const TEX_POSTE_ACESO := preload("res://sprites/vilarejo/poste.png")

@onready var turma: Node2D = $Turma
@onready var caixa = $CaixaDialogo
@onready var saida: Node = $Saida
@onready var noite: CanvasModulate = $Noite

var etapa: Etapa = Etapa.esperando
var _gatos: Array = []
var _presentes: Array = []
var _t_festa: float = 0.0
var _t_pulos: float = 0.0
var _t_coracoes: float = 0.0


func _ready() -> void:
	if OS.has_feature("editor") and debug_quantidade >= 0:
		_simular(debug_quantidade)
	_posicionar_gatos()
	caixa.dialogo_terminou.connect(_ao_fechar_conversa)
	if saida.has_signal("barrada"):
		saida.barrada.connect(_ao_barrar)
	saida.trancada = true
	# OS LAMPIÕES COMEÇAM APAGADOS: QUEM ACENDE A RUA DESDE O SORO SÃO OS
	# RATOS, E NESTA PRAÇA ELES NÃO ACENDERAM.
	for l in get_tree().get_nodes_in_group("luz_praca"):
		l.set_meta("energia", l.energy)
		l.energy = 0.0


func _process(delta: float) -> void:
	match etapa:
		Etapa.esperando:
			if _x_jogador() >= x_gatilho and caixa.esta_livre():
				_comecar()
		Etapa.festa:
			_t_festa += delta
			_animar_festa(delta)
			if _t_festa >= duracao_festa:
				etapa = Etapa.depois
				caixa.iniciar(_linhas(FalasPraca.DEPOIS))
		Etapa.depois:
			_animar_festa(delta * 0.5)
		Etapa.livre:
			_animar_festa(delta * 0.25)
			_conversas_soltas()


# ──────────────────────────────────────────────── roteiro

func _comecar() -> void:
	if _gatos.is_empty():
		etapa = Etapa.depois
		caixa.iniciar(_linhas(FalasPraca.SEM_GATOS))
		return
	etapa = Etapa.reuniao
	caixa.iniciar(_linhas(FalasPraca.REUNIAO))


func _ao_fechar_conversa() -> void:
	match etapa:
		Etapa.reuniao:
			etapa = Etapa.festa
			_t_festa = 0.0
			_acender_a_praca()
		Etapa.depois:
			etapa = Etapa.livre
			saida.trancada = false


# A SAÍDA AINDA TRANCADA (O JOGADOR CORREU POR CIMA DA CONVERSA DE ALGUM JEITO):
# A REUNIÃO COMEÇA ALI MESMO.
func _ao_barrar() -> void:
	if etapa == Etapa.esperando and caixa.esta_livre():
		_comecar()


func _acender_a_praca() -> void:
	for l in get_tree().get_nodes_in_group("luz_praca"):
		create_tween().tween_property(l, "energy", l.get_meta("energia", 1.0), 0.6).set_delay(randf() * 1.2)
	for s in get_tree().get_nodes_in_group("poste_praca"):
		s.texture = TEX_POSTE_ACESO
	create_tween().tween_property(noite, "color", cor_depois, 1.5)
	# OS ESTANDARTES DO VERMIS CAEM: TOMBAM, ESCORREGAM E SOMEM.
	for e in get_tree().get_nodes_in_group("estandarte_praca"):
		var t := create_tween()
		t.set_parallel(true)
		var lado := -1.0 if randf() < 0.5 else 1.0
		t.tween_property(e, "rotation", lado * 0.5, 0.6).set_delay(randf() * 0.8)
		t.tween_property(e, "position:y", e.position.y + 40.0, 0.8).set_delay(0.3).set_ease(Tween.EASE_IN)
		t.tween_property(e, "modulate:a", 0.0, 0.5).set_delay(0.8)


# ──────────────────────────────────────────────── gatos

func _posicionar_gatos() -> void:
	var personagens := FalasFogueira.resolver(Estado.salvos_ids)
	var lugares := turma.get_children()
	if personagens.size() > lugares.size():
		push_warning("Praça: %d gatos e só %d lugares em Turma." % [personagens.size(), lugares.size()])
	for i in mini(personagens.size(), lugares.size()):
		var g = cena_gatinho.instantiate()
		turma.add_child(g)
		g.configurar(personagens[i])
		g.global_position = lugares[i].global_position
		# OS LUGARES DO FUNDO (MARCADOS COM z NEGATIVO) FICAM ATRÁS DA FILA DA FRENTE.
		g.z_index = lugares[i].z_index
		g.corpo.flip_h = randf() < 0.5
		g.set_meta("y_base", g.corpo.position.y)
		g.set_meta("proximo_pulo", randf_range(0.0, 0.6))
		_gatos.append(g)
		_presentes.append(personagens[i]["id"])


# PULOS E CORAÇÕES. NA FESTA É TUDO JUNTO; DEPOIS, DE VEZ EM QUANDO, PRA PRAÇA
# CONTINUAR VIVA ENQUANTO O GRIMALKIN CONVERSA COM CADA UM.
func _animar_festa(delta: float) -> void:
	for g in _gatos:
		var falta: float = g.get_meta("proximo_pulo") - delta
		if falta <= 0.0:
			_pular(g)
			var ritmo := 0.6 if etapa == Etapa.festa else 3.5
			falta = randf_range(ritmo, ritmo * 2.0)
		g.set_meta("proximo_pulo", falta)
	_t_coracoes -= delta
	if _t_coracoes <= 0.0 and not _gatos.is_empty():
		_coracao(_gatos.pick_random())
		_t_coracoes = 0.25 if etapa == Etapa.festa else 1.6


func _pular(g) -> void:
	var y0: float = g.get_meta("y_base")
	var t: Tween = g.create_tween()
	t.tween_property(g.corpo, "position:y", y0 - 7.0, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(g.corpo, "position:y", y0, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _coracao(g) -> void:
	var s := Sprite2D.new()
	s.texture = TEX_CORACAO
	s.z_index = 3
	add_child(s)
	s.global_position = g.global_position + Vector2(randf_range(-4, 4), -24)
	var t := s.create_tween()
	t.set_parallel(true)
	t.tween_property(s, "position:y", s.position.y - 16.0, 1.0)
	t.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.5)
	t.chain().tween_callback(s.queue_free)


func _conversas_soltas() -> void:
	var livre: bool = caixa.esta_livre()
	var perto = _gato_mais_perto()
	for g in _gatos:
		g.mostrar_indicador(livre and g == perto, false)
	if perto and livre and Input.is_action_just_pressed("interagir"):
		var falas := FalasPraca.falas_do_gato(perto.personagem["id"])
		var fonte: Array = falas["praca_repetir"] if perto.conversou else falas["praca"]
		perto.conversou = true
		caixa.iniciar(_linhas_do_gato(fonte, perto))


func _gato_mais_perto():
	var px := _x_jogador()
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


func _x_jogador() -> float:
	var jogadores := get_tree().get_nodes_in_group("Player")
	if jogadores.is_empty():
		return -INF
	var p = jogadores[0]
	return p.centro_x() if p.has_method("centro_x") else p.global_position.x


# ──────────────────────────────────────────────── falas

func _gato_por_id(id: String):
	for g in _gatos:
		if g.personagem["id"] == id:
			return g
	return null


func _linhas(fonte: Array) -> Array:
	var linhas: Array = []
	var qtd := _gatos.size()
	for l in fonte:
		if l.has("se_qtd") and l["se_qtd"] != ("um" if qtd == 1 else "varios"):
			continue
		if l.has("se_ausente") and _presentes.has(l["se_ausente"]):
			continue
		var texto: String = l["texto"].replace("{n}", FalasFogueira.por_extenso(qtd))
		var quem = l.get("quem", "narracao")
		if quem is String and quem == "grimalkin":
			linhas.append({"nome": "Grimalkin", "retrato": retrato_grimalkin, "texto": texto})
			continue
		if quem is String and quem == "narracao":
			linhas.append({"narracao": true, "retrato": null, "texto": texto})
			continue
		var gato = null
		if quem is String:
			gato = _gato_por_id(quem)
			if gato == null:
				continue
		else:
			for id in quem:
				gato = _gato_por_id(id)
				if gato:
					break
			if gato == null and not _gatos.is_empty():
				gato = _gatos[0]
			if gato == null:
				continue
		linhas.append({"nome": gato.personagem["nome"], "retrato": gato.retrato(), "texto": texto})
	return linhas


func _linhas_do_gato(fonte: Array, gato) -> Array:
	var linhas: Array = []
	for l in fonte:
		if l.has("se_presente") and not _presentes.has(l["se_presente"]):
			continue
		linhas.append({"nome": gato.personagem["nome"], "retrato": gato.retrato(), "texto": l["texto"]})
	return linhas


# ──────────────────────────────────────────────── debug

func _simular(n: int) -> void:
	Estado.salvos_ids.clear()
	for i in mini(n, FalasFogueira.PERSONAGENS.size()):
		Estado.salvos_ids.append(FalasFogueira.PERSONAGENS[i]["id"])
	print("Praça (debug): %d gatos." % Estado.salvos_ids.size())
