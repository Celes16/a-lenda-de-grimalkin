extends CanvasLayer
# MENU DE PAUSA: ESC DURANTE O JOGO.
#
# FICA DENTRO DA HUD (entidades/hud.tscn), QUE JÁ ESTÁ EM TODAS AS FASES. ASSIM
# A PAUSA FUNCIONA EM QUALQUER CENA SEM PRECISAR DE AUTOLOAD NOVO NAS
# CONFIGURAÇÕES DO PROJETO, E NÃO APARECE NO MENU INICIAL (QUE NÃO TEM HUD).
#
# CENA:
#   Pausa (CanvasLayer)        <- Layer 15, Process Mode "Always", Visible desligado
#   ├── Fundo (ColorRect)
#   ├── Centro (VBoxContainer): Titulo, Continuar, Opcoes, Menu, Sair
#   └── PainelOpcoes           <- entidades/opcoes.tscn, a mesma do menu inicial
#
# PROCESS MODE "ALWAYS": COM A ÁRVORE PAUSADA, SÓ ESTA CAMADA (E OS FILHOS
# DELA) CONTINUA RECEBENDO TECLA.

## CENA DO BOTÃO "MENU PRINCIPAL".
@export_file("*.tscn") var cena_menu: String = "res://scene/menu_inicial.tscn"

@onready var centro: Control = $Centro
@onready var botao_continuar: Button = $Centro/Continuar
@onready var botao_opcoes: Button = $Centro/Opcoes
@onready var botao_menu: Button = $Centro/Menu
@onready var botao_sair: Button = $Centro/Sair
@onready var painel_opcoes: Control = $PainelOpcoes


func _ready() -> void:
	visible = false
	botao_continuar.pressed.connect(fechar)
	botao_opcoes.pressed.connect(_abrir_opcoes)
	botao_menu.pressed.connect(_ir_ao_menu)
	botao_sair.pressed.connect(func(): get_tree().quit())
	painel_opcoes.fechado.connect(_ao_fechar_opcoes)


# _unhandled_input: O PAINEL DE OPÇÕES (FILHO DESTA CAMADA) RECEBE O ESC
# ANTES E O MARCA COMO TRATADO PRA SE FECHAR. ASSIM O MESMO ESC NÃO FECHA AS
# OPÇÕES E A PAUSA JUNTAS.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		get_viewport().set_input_as_handled()
		fechar()
	elif _pode_abrir():
		get_viewport().set_input_as_handled()
		abrir()


func abrir() -> void:
	visible = true
	centro.visible = true
	painel_opcoes.visible = false
	get_tree().paused = true
	botao_continuar.grab_focus()


func fechar() -> void:
	visible = false
	get_tree().paused = false


# COM A ÁRVORE JÁ PAUSADA POR OUTRA COISA (A TELA DE FIM DE JOGO), A PAUSA NÃO
# ABRE: "CONTINUAR" DESPAUSARIA O JOGO POR BAIXO DA TELA DE FIM DE JOGO.
func _pode_abrir() -> bool:
	return not get_tree().paused


func _abrir_opcoes() -> void:
	centro.visible = false
	painel_opcoes.abrir()


func _ao_fechar_opcoes() -> void:
	centro.visible = true
	botao_opcoes.grab_focus()


# A PARTIDA NÃO TEM SAVE: VOLTAR AO MENU ENCERRA ESTA PARTIDA, IGUAL AO BOTÃO
# DA TELA DE FIM DE JOGO.
func _ir_ao_menu() -> void:
	get_tree().paused = false
	Estado.resetar()
	get_tree().change_scene_to_file(cena_menu)
