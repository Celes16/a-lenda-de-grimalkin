extends Node2D
# ACAMPAMENTO DA FOGUEIRA: FASE DE DESCANSO ENTRE DOIS RESGATES.
#
# SEM INIMIGOS, SEM BAÚS, SEM ARMADILHAS E SEM PORTAL COM CONTAGEM. A VIDA DO
# GRIMALKIN VOLTA AO MÁXIMO SÓ POR A CENA SER NOVA (O Player NASCE COM A VIDA CHEIA).
#
# O MESMO SCRIPT SERVE PRAS DUAS FOGUEIRAS (CAMPO "Visita" NO INSPETOR):
#   1 -> DEPOIS DA FLORESTA. UM GATO EXPLICA AS LATAS (TECLA I) E ENTREGA O
#        AMULETO DO ESCUDO (TECLA K, 4 CARGAS).
#   2 -> REENCONTRO ANTES DO CASTELO. UM GATO AVISA DO PERIGO DO CASTELO E
#        OUTRO ENCHE DE NOVO O AMULETO E DÁ TRÊS LATAS.
# O QUE CADA VISITA DIZ E ENTREGA ESTÁ EM FalasFogueira.roteiro().
#
# OS GATOS QUE APARECEM SÃO OS DE Estado.salvos_ids, NA ORDEM EM QUE FORAM
# SALVOS. CADA UM OCUPA UM ASSENTO (Marker2D FILHO DE Turma).
#
# TAREFAS: CADA COISA QUE A FOGUEIRA PRECISA DIZER OU ENTREGAR FICA COM UM
# GATO, QUE MOSTRA UM "!" ATÉ CONVERSAR. A SAÍDA FICA TRANCADA ATÉ TODAS
# SEREM CUMPRIDAS. SEM NENHUM GATO SALVO, HÁ UM BILHETE PERTO DO FOGO, QUE É
# LIDO AO CHEGAR PERTO E CUMPRE TODAS DE UMA VEZ.
#
# MODO DEBUG (SÓ RODANDO PELO EDITOR):
#   - CAMPO "Debug Quantidade" NO INSPETOR: -1 USA OS GATOS DE VERDADE; DE 0
#     EM DIANTE FINGE QUE ESSA QUANTIDADE FOI SALVA (ATÉ 5 NA VISITA 1, 9 NA 2).
#   - TECLAS 0 A 9 DURANTE O JOGO: TROCAM A QUANTIDADE E RECARREGAM A CENA.
#   - TECLA R: SORTEIA QUAIS GATOS ENTRAM, MANTENDO A QUANTIDADE.
#   CADA RECARGA DO DEBUG DESFAZ A AJUDA DESTA FOGUEIRA, PRA CONVERSA PODER
#   SER TESTADA DE NOVO. O JOGO EXPORTADO IGNORA TUDO ISSO.
#   NADA APARECE NA TELA: A QUANTIDADE EM USO SAI SÓ NO PAINEL SAÍDA DO EDITOR.

@export_group("Visita")
## 1 = PRIMEIRA FOGUEIRA (DEPOIS DA FLORESTA). 2 = REENCONTRO ANTES DO CASTELO.
@export_range(1, 2) var visita: int = 1

@export_group("Gatinhos")
## CENA entidades/gatinho_fogueira.tscn.
@export var cena_gatinho: PackedScene
## RETRATO DO GRIMALKIN NAS FALAS DELE (O MESMO DA CONVERSA COM A ÍRIS).
@export var retrato_grimalkin: Texture2D

@export_group("Debug")
## -1 = GATOS REALMENTE SALVOS. 0 EM DIANTE = SIMULA ESSA QUANTIDADE.
## SÓ VALE RODANDO PELO EDITOR.
@export_range(-1, 9) var debug_quantidade: int = -1

## SEM GATOS NA FOGUEIRA, O BILHETE É LIDO QUANDO O CENTRO DO GRIMALKIN
## FICA A ESTA DISTÂNCIA (EM X) DO FOGO.
const DISTANCIA_DO_BILHETE := 36.0
## COR DO NOME DAS TECLAS DENTRO DAS FALAS. A MESMA DO "E" DOS INDICADORES.
const COR_TECLA := "#ffb03c"

# QUANTIDADE ESCOLHIDA PELAS TECLAS. static PORQUE A CENA É RECARREGADA E
# UMA VARIÁVEL COMUM VOLTARIA A -1 JUNTO COM ELA.
static var _debug_por_tecla: int = -1
static var _debug_sortear: bool = false

@onready var assentos: Node2D = $Turma
@onready var fogueira: Node2D = $Fogueira
@onready var caixa = $CaixaDialogo
# OPCIONAL: SEM ELA AS TAREFAS FUNCIONAM, SÓ NÃO HÁ SAÍDA PRA TRANCAR.
@onready var saida: Node = get_node_or_null("Saida")

var _roteiro: Dictionary = {}
# NOME DESTA FOGUEIRA NO Estado ("acampamento", "acampamento2").
var _id_fogueira: String = ""

var _gatos: Array = []
# IDS DOS PERSONAGENS PRESENTES, PRAS FALAS "se_presente" / "se_ausente".
var _presentes: Array = []

# TAREFA ("presente" OU "aviso") -> GATO QUE CUIDA DELA (null = BILHETE).
# SÓ ENTRAM AS TAREFAS AINDA NÃO CUMPRIDAS.
var _tarefas: Dictionary = {}
# QUEM JÁ ENTREGOU O PRESENTE NESTA VISITA: NAS CONVERSAS SEGUINTES ELE
# REPETE O LEMBRETE DAS TECLAS.
var _quem_deu_presente = null
# TAREFAS QUE A CONVERSA ABERTA VAI CUMPRIR QUANDO FECHAR. A ENTREGA ACONTECE
# NO FIM, E NÃO NO COMEÇO: A HUD SÓ MUDA DEPOIS QUE O JOGADOR LEU AS FALAS.
var _cumprir_ao_fechar: Array = []


func _ready() -> void:
	_roteiro = FalasFogueira.roteiro(visita)
	_id_fogueira = scene_file_path.get_file().get_basename() if scene_file_path != "" else name

	if _debug_ativo():
		var n := _debug_por_tecla if _debug_por_tecla >= 0 else debug_quantidade
		if n >= 0:
			_simular_resgate(n)
		# NO PAINEL SAÍDA, E NÃO NA TELA: ASSIM A CENA FICA IGUAL À DO JOGO DE
		# VERDADE MESMO DURANTE OS TESTES.
		print("Acampamento (debug): %d gatos. Teclas 0-9 trocam a quantidade, R sorteia." % Estado.salvos_ids.size())

	_posicionar_gatos()
	_distribuir_tarefas()

	caixa.dialogo_terminou.connect(_ao_fechar_conversa)
	if saida:
		if saida.has_signal("barrada"):
			saida.barrada.connect(_ao_tentar_sair)
	_atualizar_saida()


func _process(_delta: float) -> void:
	var livre: bool = caixa.esta_livre()
	var perto = _gato_mais_perto()

	# SÓ O GATO MAIS PRÓXIMO MOSTRA O "E". COM DOIS GATOS LADO A LADO, DOIS
	# INDICADORES ACESOS NÃO DIRIAM COM QUEM A CONVERSA VAI ABRIR.
	for g in _gatos:
		g.mostrar_indicador(livre and g == perto, livre)

	if perto and livre and Input.is_action_just_pressed("interagir"):
		_conversar(perto)
		return

	# SEM GATOS, O BILHETE ABRE SOZINHO PERTO DO FOGO. SEM TECLA: NÃO HÁ "E"
	# NENHUM NA TELA PRA AVISAR QUE DÁ PRA INTERAGIR COM A FOGUEIRA.
	if _gatos.is_empty() and livre and not _tarefas.is_empty() and _jogador_perto_do_fogo():
		_cumprir_ao_fechar = _tarefas.keys()
		caixa.iniciar(_linhas(_roteiro["sem_gatos"], null))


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
		if tecla.keycode >= KEY_0 and tecla.keycode <= KEY_9:
			n = tecla.keycode - KEY_0
		elif tecla.keycode >= KEY_KP_0 and tecla.keycode <= KEY_KP_9:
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


# DECIDE QUEM CUIDA DE CADA TAREFA PENDENTE. COM DOIS GATOS OU MAIS, O AVISO
# E O PRESENTE FICAM COM GATOS DIFERENTES; COM UM SÓ, ELE FAZ OS DOIS.
func _distribuir_tarefas() -> void:
	_tarefas.clear()
	if not Estado.fogueiras_concluidas.has(_id_fogueira):
		_tarefas["presente"] = _primeiro_da_ordem(_roteiro["ordem_presente"], null)
	if not (_roteiro["aviso"] as Array).is_empty():
		_tarefas["aviso"] = _primeiro_da_ordem(_roteiro["ordem_aviso"], _tarefas.get("presente"))
	_atualizar_destaques()


# O PRIMEIRO GATO PRESENTE NA ORDEM, EVITANDO "evitar" SE HOUVER OUTRO. SEM
# NINGUÉM DA ORDEM NA FOGUEIRA, FICA O PRIMEIRO SENTADO. SEM GATOS, null.
func _primeiro_da_ordem(ordem: Array, evitar):
	if _gatos.is_empty():
		return null
	var candidatos: Array = []
	for id in ordem:
		for g in _gatos:
			if g.personagem["id"] == id:
				candidatos.append(g)
	for g in _gatos:
		if not candidatos.has(g):
			candidatos.append(g)
	for g in candidatos:
		if g != evitar:
			return g
	return candidatos[0]


func _atualizar_destaques() -> void:
	for g in _gatos:
		g.destaque = _tarefas.values().has(g)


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


func _jogador_perto_do_fogo() -> bool:
	var jogadores := get_tree().get_nodes_in_group("Player")
	if jogadores.is_empty():
		return false
	var p: Node2D = jogadores[0]
	var px: float = p.centro_x() if p.has_method("centro_x") else p.global_position.x
	return absf(px - fogueira.global_position.x) <= DISTANCIA_DO_BILHETE

# ──────────────────────────────────────────────── conversas

func _conversar(gato) -> void:
	var p: Dictionary = gato.personagem
	var fonte: Array
	if gato.conversou:
		fonte = p["repetir"]
	else:
		# NA SEGUNDA FOGUEIRA, QUEM JÁ ESTEVE NA PRIMEIRA TEM FALAS DE REENCONTRO.
		fonte = p.get(_roteiro["falas"], p["falas"])
	var linhas := _linhas(fonte, gato)

	# AS TAREFAS DESTE GATO VÊM DEPOIS DAS FALAS DELE: PRIMEIRO ELE É UM
	# PERSONAGEM, DEPOIS UM AVISO OU UM TUTORIAL. O AVISO VEM ANTES DO PRESENTE.
	_cumprir_ao_fechar.clear()
	for tarefa in ["aviso", "presente"]:
		if _tarefas.has(tarefa) and _tarefas[tarefa] == gato:
			linhas.append_array(_linhas(_roteiro[tarefa], gato))
			_cumprir_ao_fechar.append(tarefa)
	if _cumprir_ao_fechar.is_empty() and gato == _quem_deu_presente:
		linhas.append_array(_linhas(_roteiro["lembrete"], gato))

	gato.conversou = true
	caixa.iniciar(linhas)


func _ao_fechar_conversa() -> void:
	if _cumprir_ao_fechar.is_empty():
		return
	for tarefa in _cumprir_ao_fechar:
		if tarefa == "presente":
			Estado.receber_ajuda(_id_fogueira, _roteiro["escudos"], _roteiro["latas"])
			_quem_deu_presente = _tarefas.get("presente")
		_tarefas.erase(tarefa)
	_cumprir_ao_fechar.clear()
	_atualizar_destaques()
	_atualizar_saida()


func _atualizar_saida() -> void:
	if saida and "trancada" in saida:
		saida.trancada = not _tarefas.is_empty()


# A SAÍDA ESTÁ TRANCADA E O GRIMALKIN ENCOSTOU NELA. QUEM CHAMA É UM DOS GATOS
# QUE AINDA TÊM ALGO PRA DIZER.
func _ao_tentar_sair() -> void:
	if not caixa.esta_livre():
		return
	var quem = null
	for g in _tarefas.values():
		if g != null:
			quem = g
			break
	var fonte: Array = FalasFogueira.CHAMADO if quem else FalasFogueira.CHAMADO_SEM_GATOS
	caixa.iniciar(_linhas(fonte, quem))


# TRANSFORMA AS LINHAS DE FalasFogueira NO FORMATO DA CAIXA DE DIÁLOGO.
# gato PODE SER null (O BILHETE, SEM NINGUÉM NA FOGUEIRA).
func _linhas(fonte: Array, gato) -> Array:
	var faltam: int = Estado.total_deixados()
	var nome: String = gato.personagem["nome"] if gato else ""
	var retrato_gato: Texture2D = gato.retrato() if gato else null
	var linhas: Array = []

	for l in fonte:
		if not _condicao_ok(l, faltam):
			continue
		var texto := _formatar(l["texto"], faltam, nome)
		match l.get("quem", "gato"):
			"grimalkin":
				linhas.append({"nome": "Grimalkin", "retrato": retrato_grimalkin, "texto": texto})
			"narracao":
				linhas.append({"narracao": true, "retrato": retrato_gato, "texto": texto})
			_:
				linhas.append({"nome": nome, "retrato": retrato_gato, "texto": texto})
	return linhas


func _formatar(texto: String, faltam: int, nome: String) -> String:
	# A TECLA SAI DO MAPA DE ENTRADA, ENTÃO A FALA ACOMPANHA SE ELA MUDAR.
	# EM COR: É A PALAVRA QUE O JOGADOR PRECISA LEMBRAR DEPOIS DA CONVERSA.
	var tecla_i := "[color=%s]%s[/color]" % [COR_TECLA, Estado.nome_da_tecla("comer_salmao")]
	var tecla_k := "[color=%s]%s[/color]" % [COR_TECLA, Estado.nome_da_tecla("escudo")]
	return texto \
		.replace("{faltam}", FalasFogueira.por_extenso(faltam)) \
		.replace("{I}", tecla_i) \
		.replace("{K}", tecla_k) \
		.replace("{nome}", nome)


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


# PREENCHE O Estado COMO SE AS FLORESTAS TIVESSEM TERMINADO COM n GATOS SALVOS.
# NA VISITA 1 SÓ ENTRAM OS GATOS DA PRIMEIRA FLORESTA (OS DA FLORESTA 2 AINDA
# NÃO FORAM ENCONTRADOS); NA VISITA 2 ENTRAM OS DAS DUAS.
func _simular_resgate(n: int) -> void:
	var possiveis: Array = FalasFogueira.PERSONAGENS.filter(
		func(p): return p["id"].begins_with("floresta_gato_") \
			or (visita == 2 and p["id"].begins_with("floresta2_gato_")))
	var total := possiveis.size()
	n = clampi(n, 0, total)
	var ordem := range(total)
	if _debug_sortear:
		ordem.shuffle()
	Estado.salvos_ids.clear()
	for i in n:
		Estado.salvos_ids.append(possiveis[ordem[i]]["id"])
	Estado.deixados.clear()
	Estado.deixados.append(total - n)
	# DESFAZ A AJUDA DESTA FOGUEIRA: SEM ISSO, DEPOIS DA PRIMEIRA CONVERSA,
	# TODA RECARGA DO DEBUG MOSTRARIA O ACAMPAMENTO JÁ SEM OS "!".
	Estado.fogueiras_concluidas.erase(_id_fogueira)
	if visita == 1:
		Estado.recebeu_presente = false
		Estado.escudos = 0
	else:
		# NA SEGUNDA FOGUEIRA O GRIMALKIN JÁ PASSOU PELA PRIMEIRA: CHEGA COM O
		# AMULETO QUASE VAZIO, PRA DAR PRA VER A RECARGA NA HUD.
		Estado.recebeu_presente = true
		Estado.escudos = 1
	Estado.latas = 0
	# OS SINAIS AVISAM A HUD, QUE JÁ DESENHOU OS VALORES ANTIGOS: O _ready DOS
	# FILHOS (A HUD É UM DELES) RODA ANTES DO _ready DESTA CENA.
	Estado.escudos_mudaram.emit(Estado.escudos)
	Estado.latas_mudaram.emit(Estado.latas)
