extends CanvasLayer
# TELA DE FIM DE JOGO.
#
# O Player.gd INSTANCIA ESTA CENA QUANDO A VIDA CHEGA A ZERO, COMO FILHA DA
# CENA ATUAL. ELA NÃO TROCA DE CENA: A FASE CONTINUA VISÍVEL ATRÁS DO FUNDO
# ESCURO, E "TENTAR DE NOVO" SÓ PRECISA RECARREGAR A CENA QUE JÁ ESTÁ ABERTA.
# COMO FILHA DA CENA, ELA SOME SOZINHA QUANDO A CENA É RECARREGADA.
#
# CENA:
#   GameOver (CanvasLayer)    <- Layer 10, Process Mode "Always"
#   ├── Fundo (ColorRect)     <- tela inteira, preto translúcido
#   └── Centro (VBoxContainer)
#       ├── Titulo (Label)
#       ├── Mensagem (Label)
#       ├── Espaco (Control)
#       ├── Tentar (Button)
#       ├── Menu (Button)
#       └── Sair (Button)
#
# O VISUAL VEM DE entidades/tema_menu.tres, O MESMO DO MENU INICIAL.
#
# OS TEXTOS SÃO EDITADOS DIRETO NOS NÓS, NO INSPETOR.

## SEGUNDOS ATÉ OS BOTÕES ACEITAREM TECLA. O ESPAÇO É PULO E TAMBÉM CONFIRMA
## BOTÃO: SEM A ESPERA, QUEM ESTIVESSE APERTANDO PULO NA HORA DA MORTE
## REINICIARIA SEM NEM VER A TELA.
@export var espera_botoes: float = 0.6
## DURAÇÃO DO ESCURECIMENTO, EM SEGUNDOS.
@export var duracao_fade: float = 0.6
## CENA DO BOTÃO "MENU PRINCIPAL". CAMINHO ESCRITO AQUI E NÃO A CENA PRINCIPAL
## DO PROJETO: ENQUANTO A CENA PRINCIPAL FOR A ABERTURA (game.tscn), O BOTÃO
## LEVAVA PRA PRIMEIRA FASE EM VEZ DO MENU.
@export_file("*.tscn") var cena_menu: String = "res://scene/menu_inicial.tscn"

@onready var fundo: ColorRect = $Fundo
@onready var centro: Control = $Centro
@onready var botao_tentar: Button = $Centro/Tentar
@onready var botao_menu: Button = $Centro/Menu
@onready var botao_sair: Button = $Centro/Sair


func _ready() -> void:
	# PAUSA TUDO QUE ESTÁ NA CENA: ZUMBIS, PLATAFORMAS, ESPINHOS E A MÚSICA.
	# ESTA CAMADA CONTINUA RODANDO PORQUE O Process Mode DELA É "Always",
	# E OS FILHOS HERDAM ISSO.
	get_tree().paused = true

	fundo.modulate.a = 0.0
	centro.modulate.a = 0.0
	_ligar_botoes(false)

	botao_tentar.pressed.connect(_tentar_de_novo)
	botao_menu.pressed.connect(_ir_ao_menu)
	botao_sair.pressed.connect(_sair)

	var t := create_tween()
	t.tween_property(fundo, "modulate:a", 1.0, duracao_fade)
	# O TEXTO ENTRA UM POUCO DEPOIS DO FUNDO, PRA NÃO DISPUTAR COM A FASE
	# AINDA CLARA ATRÁS DELE.
	t.parallel().tween_property(centro, "modulate:a", 1.0, duracao_fade).set_delay(duracao_fade * 0.5)

	# O SEGUNDO ARGUMENTO true FAZ O TIMER CORRER COM O JOGO PAUSADO.
	await get_tree().create_timer(espera_botoes, true).timeout
	_ligar_botoes(true)
	# FOCO NO PRIMEIRO BOTÃO: SEM ELE, SETAS E ENTER NÃO FAZEM NADA ATÉ O
	# JOGADOR CLICAR COM O MOUSE.
	botao_tentar.grab_focus()


# VOLTA PRO COMEÇO DA FASE ATUAL, COM POÇÕES, BAÚS E GATINHOS SALVOS DO JEITO
# QUE ESTAVAM QUANDO A FASE COMEÇOU. É O QUE O GDD DESCREVE NA SEÇÃO HEALTH.
func _tentar_de_novo() -> void:
	_ligar_botoes(false)
	Estado.resetar_trecho()
	# DESPAUSAR ANTES DE RECARREGAR: O paused É DA ÁRVORE INTEIRA, NÃO DA CENA,
	# E A CENA NOVA NASCERIA CONGELADA.
	get_tree().paused = false
	get_tree().reload_current_scene()


# ZERA O PROGRESSO E VAI PRO MENU INICIAL.
func _ir_ao_menu() -> void:
	_ligar_botoes(false)
	Estado.resetar()
	get_tree().paused = false
	get_tree().change_scene_to_file(cena_menu)


func _sair() -> void:
	get_tree().quit()


func _ligar_botoes(ligar: bool) -> void:
	for b in [botao_tentar, botao_menu, botao_sair]:
		b.disabled = not ligar
