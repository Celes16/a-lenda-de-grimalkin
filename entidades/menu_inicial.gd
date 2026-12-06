extends Node2D
# MENU INICIAL (TITLE SCREEN DO GDD).
#
# PRECISA SER A CENA PRINCIPAL DO PROJETO: É ELA QUE CARREGA E APLICA AS
# CONFIGURAÇÕES SALVAS (VOLUME E JANELA) QUANDO O JOGO ABRE, E É PRA ELA QUE
# O "MENU PRINCIPAL" DA TELA DE FIM DE JOGO VOLTA.
#
# CENA:
#   MenuInicial (Node2D)
#   ├── Cenario          <- entidades/cenario_menu.tscn: céu, floresta, Grimalkin
#   ├── MusicaDaCena
#   └── Interface (CanvasLayer)
#       └── Raiz (Control, tema_menu.tres)
#           ├── Logo (TextureRect)
#           ├── Botoes (VBoxContainer): Novo jogo, Opções, Créditos, Sair
#           ├── PainelCreditos
#           └── PainelOpcoes  <- entidades/opcoes.tscn

## CENA ONDE O JOGO NOVO COMEÇA: A ABERTURA COM A ÍRIS.
@export_file("*.tscn") var cena_novo_jogo: String = "res://scene/game.tscn"

@onready var botoes: Control = %Botoes
@onready var botao_novo_jogo: Button = %BotaoNovoJogo
@onready var botao_opcoes: Button = %BotaoOpcoes
@onready var botao_creditos: Button = %BotaoCreditos
@onready var botao_sair: Button = %BotaoSair
@onready var painel_creditos: Control = %PainelCreditos
@onready var botao_voltar_creditos: Button = %VoltarCreditos
@onready var painel_opcoes: Control = %PainelOpcoes


func _ready() -> void:
	# VINDO DA TELA DE FIM DE JOGO A ÁRVORE JÁ CHEGA DESPAUSADA, MAS NÃO CUSTA
	# GARANTIR: UM MENU PAUSADO NÃO RESPONDERIA A NADA.
	get_tree().paused = false
	Configuracoes.iniciar()

	painel_creditos.visible = false

	botao_novo_jogo.pressed.connect(_novo_jogo)
	botao_opcoes.pressed.connect(_abrir_opcoes)
	botao_creditos.pressed.connect(_abrir_creditos)
	botao_sair.pressed.connect(_sair)
	botao_voltar_creditos.pressed.connect(_fechar_creditos)
	painel_opcoes.fechado.connect(_mostrar_menu.bind(botao_opcoes))

	# FOCO INICIAL: SEM ELE, SETAS E ENTER NÃO FAZEM NADA ATÉ ALGUÉM CLICAR.
	botao_novo_jogo.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if painel_creditos.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_fechar_creditos()


func _novo_jogo() -> void:
	botoes.visible = false
	# PARTIDA NOVA DE VERDADE: POÇÕES, BAÚS, GATINHOS SALVOS E A CONVERSA COM
	# A ÍRIS VOLTAM AO ZERO.
	Estado.resetar()
	get_tree().change_scene_to_file(cena_novo_jogo)


func _abrir_opcoes() -> void:
	# OS BOTÕES DO MENU SOMEM ENQUANTO UM PAINEL ESTÁ ABERTO. VISÍVEIS, ELES
	# CONTINUARIAM RECEBENDO FOCO PELAS SETAS ATRÁS DO PAINEL.
	botoes.visible = false
	painel_opcoes.abrir()


func _abrir_creditos() -> void:
	botoes.visible = false
	painel_creditos.visible = true
	botao_voltar_creditos.grab_focus()


func _fechar_creditos() -> void:
	painel_creditos.visible = false
	_mostrar_menu(botao_creditos)


# DEVOLVE O FOCO PRO BOTÃO QUE ABRIU O PAINEL, PRA O JOGADOR CONTINUAR DE
# ONDE ESTAVA.
func _mostrar_menu(foco: Button) -> void:
	botoes.visible = true
	foco.grab_focus()


func _sair() -> void:
	get_tree().quit()
