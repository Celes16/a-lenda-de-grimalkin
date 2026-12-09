extends Node2D
# SALÃO DO TRONO: A LUTA COM O FERRUGEM, NO ESTILO DOS JOGOS DE LUTA (DUAS
# BARRAS COMPRIDAS NO ALTO, "LUTE!" NO COMEÇO).
#
# PRIMEIRA VEZ: CONVERSA DE APRESENTAÇÃO, "LUTE!" E A LUTA.
# MORREU NA LUTA: A TELA DE FIM DE JOGO RECARREGA ESTA CENA, E A CONVERSA
# NÃO SE REPETE (Estado.encontros GUARDA QUE ELA JÁ ACONTECEU). O FERRUGEM
# RUGE, UM "!" APARECE EM CIMA DELE, "LUTE!" E ELE ATACA DE NOVO.
# AS LATAS E OS ESCUDOS VOLTAM PRO QUE O GRIMALKIN TINHA AO ENTRAR NO SALÃO
# (O SALÃO É UMA CENA PRÓPRIA, E A SAÍDA DO PARKOUR TIRA A FOTO DO ESTADO).
#
# VITÓRIA: O FERRUGEM CAI DE JOELHOS, OS MINI ROBÔS QUEBRAM, "ACABE COM ELE?"
# APARECE (O FINAL CLÁSSICO DOS JOGOS DE LUTA) E UM "E" SOBE EM CIMA DELE. A
# CONVERSA TEM A ESCOLHA ENTRE POUPAR E TERMINAR A LUTA; AS DUAS TERMINAM COM
# O GRIMALKIN POUPANDO O FERRUGEM, E ELE CONTA O PLANO DO VERMIS. DEPOIS DISSO
# A PORTA DO FUNDO ABRE.
#
# CENA (O QUE ESTE SCRIPT PROCURA):
#   Ferrugem, Player, HUD, HudLuta, CaixaDialogo, Porta (level_end trancado),
#   PortaFechada (Sprite2D) e IndicadorE (Label, em cima do Ferrugem)

@export var retrato_grimalkin: Texture2D
## FAIXA DA LUTA. A CENA COMEÇA COM A MÚSICA DO CASTELO E TROCA NO "LUTE!".
@export var musica_luta: AudioStream
## FAIXA DEPOIS DA VITÓRIA, NA CONVERSA.
@export var musica_conversa: AudioStream
## A QUE DISTÂNCIA (EM X) DO FERRUGEM CAÍDO O "E" APARECE.
@export var distancia_conversa: float = 40.0

const ENC_APRESENTADO := "ferrugem_apresentado"
const ENC_POUPADO := "ferrugem_poupado"

const APRESENTACAO := [
	{"quem": "narracao", "texto": "No fim do salão, ao lado do trono vazio, um rato enorme espera. Um dos braços dele é de ferro."},
	{"quem": "ferrugem", "texto": "Então é você. O gato que anda acordando a vila."},
	{"quem": "grimalkin", "texto": "E você guarda a porta do Vermis."},
	{"quem": "ferrugem", "texto": "Eu sou o Ferrugem. Fui o primeiro a beber o soro, antes de todo mundo. O Vermis precisava saber se funcionava."},
	{"quem": "ferrugem", "texto": "Funcionou. Depois ele me deu este braço, para eu nunca mais precisar de ninguém."},
	{"quem": "grimalkin", "texto": "Saia da frente. Eu vim pelo caldeirão, não por você."},
	{"quem": "ferrugem", "texto": "O Vermis é o único amigo que eu tenho. Ninguém passa."},
]

const DEPOIS_DA_LUTA_INICIO := [
	{"quem": "narracao", "texto": "Ferrugem está de joelhos. O braço de ferro range e não levanta mais."},
	{"quem": "ferrugem", "texto": "Anda. Termina logo. É o que o Vermis faria."},
]

const POUPAR := [
	{"quem": "grimalkin", "texto": "Não. Eu não sou o Vermis."},
]

const TERMINAR := [
	{"quem": "narracao", "texto": "Grimalkin levanta a pata. Ferrugem fecha os olhos e não se defende."},
	{"quem": "narracao", "texto": "A pata fica parada no ar."},
	{"quem": "grimalkin", "texto": "Não. Não foi para isso que eu vim."},
]

const DEPOIS_DA_LUTA_FIM := [
	{"quem": "grimalkin", "texto": "Eu estou aqui para proteger a vila."},
	{"quem": "grimalkin", "texto": "O que o Vermis está fazendo tira dessas pessoas o direito de viver. Elas nem lembravam o próprio nome."},
	{"quem": "narracao", "texto": "Ferrugem passa um bom tempo olhando para o chão."},
	{"quem": "ferrugem", "texto": "Eu achei que era por pouco tempo. Ele disse que ia deixar a vila dormindo só até a gente conseguir fugir do reino em segurança."},
	{"quem": "ferrugem", "texto": "Mas quando o soro funcionou, ele não quis mais fugir. Ele tinha poder."},
	{"quem": "ferrugem", "texto": "Começou a tratar os gatos da vila como subordinados. Zumbis que obedecem sem perguntar."},
	{"quem": "ferrugem", "texto": "Agora o plano é deixar eles mais fortes. Treinados para atacar quem pode começar uma rebelião. Gente como você."},
	{"quem": "ferrugem", "texto": "Isso me assustou. Mas ele era o meu único amigo. Eu não sabia como dizer não."},
	{"quem": "grimalkin", "texto": "Ainda dá tempo de dizer."},
	{"quem": "ferrugem", "texto": "O laboratório fica depois da ala norte. Vá. Eu não vou atrás de você."},
	{"quem": "narracao", "texto": "Ferrugem tira o cachecol roxo do pescoço e deixa no chão, ao lado do trono."},
]

enum Etapa { apresentacao, lutando, caido, conversando, fim }

var etapa: Etapa = Etapa.apresentacao

@onready var ferrugem = $Ferrugem
@onready var hud_luta = $HudLuta
@onready var hud = $HUD
@onready var caixa = $CaixaDialogo
@onready var porta: Node = $Porta
@onready var porta_fechada: CanvasItem = $PortaFechada
@onready var indicador: Label = $IndicadorE

var _jogador: Node2D = null
var _retrato_ferrugem: Texture2D


func _ready() -> void:
	_jogador = get_tree().get_nodes_in_group("Player")[0]
	_retrato_ferrugem = ferrugem.retrato()
	porta.trancada = true
	indicador.visible = false
	hud_luta.visible = false

	ferrugem.vida_mudou.connect(hud_luta.definir_chefe)
	ferrugem.derrotado.connect(_ao_derrotar)
	ferrugem.grito.connect(func(t): hud_luta.anunciar(t, Color(1, 0.45, 0.3), 0.6))
	_jogador.vida_mudou.connect(hud_luta.definir_jogador)

	if Estado.ja_encontrou(ENC_POUPADO):
		# JÁ POUPADO (A CENA FOI RECARREGADA DEPOIS DA CONVERSA): SÓ O SALÃO,
		# COM O FERRUGEM AJOELHADO E A PORTA ABERTA.
		ferrugem.ficar_derrotado()
		_abrir_porta()
		etapa = Etapa.fim
		return

	if Estado.ja_encontrou(ENC_APRESENTADO):
		# SEGUNDA TENTATIVA: SEM CONVERSA. ELE VÊ O GRIMALKIN E ATACA.
		_comecar_luta(true)
		return

	etapa = Etapa.apresentacao
	caixa.iniciar(_linhas(APRESENTACAO))
	await caixa.dialogo_terminou
	Estado.marcar_encontro(ENC_APRESENTADO)
	_comecar_luta(false)


func _process(_delta: float) -> void:
	if etapa != Etapa.caido:
		return
	var perto := absf(_x_jogador() - ferrugem.global_position.x) <= distancia_conversa
	# O "E" ACOMPANHA O FERRUGEM: ELE PODE CAIR EM QUALQUER PONTO DO SALÃO.
	indicador.global_position = ferrugem.global_position + Vector2(-8, -50)
	indicador.visible = perto and caixa.esta_livre()
	if perto and caixa.esta_livre() and Input.is_action_just_pressed("interagir"):
		_conversar()


func _comecar_luta(segunda_vez: bool) -> void:
	etapa = Etapa.lutando
	# A HUD DE SEMPRE DESCE UM POUCO E PERDE A BARRA DE VIDA PEQUENA: QUEM
	# MOSTRA A VIDA NA LUTA É A BARRA COMPRIDA DO ALTO.
	hud.offset = Vector2(0, 14)
	if hud.barra_vida:
		hud.barra_vida.visible = false
	hud_luta.visible = true
	hud_luta.definir_jogador(_jogador.vida, _jogador.VIDA_MAXIMA)
	hud_luta.definir_chefe(ferrugem.vida, ferrugem.vida_maxima)
	if musica_luta:
		Musica.tocar(musica_luta)
	ferrugem.comecar(segunda_vez)
	hud_luta.anunciar("LUTE!", Color(1, 0.69, 0.24), 0.9)


func _ao_derrotar() -> void:
	etapa = Etapa.caido
	for r in get_tree().get_nodes_in_group("mini_robo"):
		if r.has_method("quebrar"):
			r.quebrar()
	# OS TIROS QUE AINDA ESTÃO NO AR SE DESFAZEM: A LUTA ACABOU.
	for l in get_tree().get_nodes_in_group("laser"):
		if l.has_method("desfazer"):
			l.desfazer()
	hud_luta.anunciar("ACABE COM ELE?", Color(1, 0.35, 0.3), 1.6)
	if musica_conversa:
		Musica.tocar(musica_conversa)


func _conversar() -> void:
	etapa = Etapa.conversando
	indicador.visible = false
	var linhas := _linhas(DEPOIS_DA_LUTA_INICIO)
	linhas.append({
		"nome": "Grimalkin", "retrato": retrato_grimalkin,
		"opcoes": [
			{"texto": "Poupar Ferrugem", "linhas": _linhas(POUPAR)},
			{"texto": "Terminar a luta", "linhas": _linhas(TERMINAR)},
		],
	})
	linhas.append_array(_linhas(DEPOIS_DA_LUTA_FIM))
	caixa.iniciar(linhas)
	await caixa.dialogo_terminou
	Estado.marcar_encontro(ENC_POUPADO)
	_abrir_porta()
	hud_luta.visible = false
	hud.offset = Vector2.ZERO
	if hud.barra_vida:
		hud.barra_vida.visible = true
	etapa = Etapa.fim


func _abrir_porta() -> void:
	porta.trancada = false
	porta_fechada.visible = false


func _linhas(fonte: Array) -> Array:
	var linhas: Array = []
	for l in fonte:
		match l.get("quem", "narracao"):
			"grimalkin":
				linhas.append({"nome": "Grimalkin", "retrato": retrato_grimalkin, "texto": l["texto"]})
			"ferrugem":
				linhas.append({"nome": "Ferrugem", "retrato": _retrato_ferrugem, "texto": l["texto"]})
			_:
				linhas.append({"narracao": true, "retrato": null, "texto": l["texto"]})
	return linhas


func _x_jogador() -> float:
	if _jogador == null or not is_instance_valid(_jogador):
		return INF
	return _jogador.centro_x()
