extends Area2D
# BAÚ DE POÇÕES. APERTE E PERTO DELE PRA ABRIR.
#
# OS ALQUIMISTAS DA CORTE FUGIRAM PELA FLORESTA NA NOITE EM QUE O CASTELO
# CAIU E LARGARAM CAIXA PELO CAMINHO. É O QUE A ÍRIS EXPLICA NA ABERTURA.
#
# CENA: Area2D + Sprite2D + CollisionShape2D + Indicador (Label)

## PRECISA SER ÚNICO EM TODO O JOGO. SEM ISSO O SAVE TRATA TODOS OS BAÚS
## COMO O MESMO E ELES SOMEM EM MASSA.
@export var id: String = "t1_bau_01"

## QUANTAS POÇÕES ESTE BAÚ GUARDA. USE 1 E 2 MISTURADOS: SE TODOS TIVESSEM
## A MESMA QUANTIDADE, O JOGADOR CONTARIA E SABERIA QUANTOS FALTAM.
@export var quantidade: int = 2

@export_group("Aparência")
@export var textura_fechado: Texture2D
@export var textura_aberto: Texture2D

@export_group("Jogador")
@export var grupo_do_jogador: String = "Player"

signal aberto(quantidade: int)

var _jogador_perto: bool = false
var _aberto: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var indicador: Label = $Indicador


func _ready() -> void:
	indicador.visible = false
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)

	if Estado.bau_ja_aberto(id):
		_aberto = true
		_mostrar_aberto()
	elif textura_fechado:
		sprite.texture = textura_fechado


func _ao_entrar(corpo: Node) -> void:
	if not corpo.is_in_group(grupo_do_jogador):
		return
	_jogador_perto = true
	# NÃO MOSTRA O AVISO NUM BAÚ JÁ VAZIO.
	indicador.visible = not _aberto


func _ao_sair(corpo: Node) -> void:
	if not corpo.is_in_group(grupo_do_jogador):
		return
	_jogador_perto = false
	indicador.visible = false


func _process(_delta: float) -> void:
	if _aberto or not _jogador_perto:
		return
	if Input.is_action_just_pressed("interagir"):
		print("baú viu o E | qtd: ", quantidade)
		_abrir()


func _abrir() -> void:
	print("BAÚ ABRIU: ", id, " dando ", quantidade)
	_aberto = true
	indicador.visible = false
	Estado.abrir_bau(id)
	Estado.ganhar_pocoes(quantidade)
	_mostrar_aberto()
	aberto.emit(quantidade)


func _mostrar_aberto() -> void:
	if textura_aberto:
		sprite.texture = textura_aberto
	else:
		# SEM ARTE DE BAÚ ABERTO AINDA: ESCURECE PRA DAR ALGUM FEEDBACK.
		sprite.modulate = Color(0.5, 0.5, 0.5)
