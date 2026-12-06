extends AnimatableBody2D
# PLATAFORMA QUE CAI. O JOGADOR PISA, ELA TREME, E CAI.
#
# AnimatableBody2D E NÃO StaticBody2D: ELA PRECISA SE MOVER CARREGANDO
# QUEM ESTÁ EM CIMA. COM StaticBody2D O JOGADOR FICARIA FLUTUANDO.
#
# CENA:
#   PlataformaCai (AnimatableBody2D)
#   ├── Sprite2D
#   ├── CollisionShape2D   <- o chão da plataforma
#   └── Detector (Area2D)  <- uma faixa FINA logo acima, pra sentir o pé
#       └── CollisionShape2D

## SEGUNDOS DE TREMOR ANTES DE CAIR. É O AVISO -- SEM ELE A ARMADILHA
## É INJUSTA, PORQUE O JOGADOR NÃO TEM COMO REAGIR.
@export var aviso: float = 0.5
## FORÇA DA QUEDA.
@export var gravidade_queda: float = 900.0
## SEGUNDOS ATÉ VOLTAR PRO LUGAR. 0 = NÃO VOLTA (GALHO QUE QUEBRA).
@export var tempo_pra_voltar: float = 3.0
## QUANTO O SPRITE BALANÇA DURANTE O AVISO, EM PIXELS.
@export var amplitude_tremor: float = 1.5
@export var grupo_do_jogador: String = "Player"

signal caiu

enum Fase { parada, tremendo, caindo, sumida }

var fase: Fase = Fase.parada
var _tempo: float = 0.0
var _velocidade_y: float = 0.0
var _origem: Vector2

@onready var sprite: Node2D = $Sprite2D
@onready var detector: Area2D = $Detector
@onready var forma: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_origem = position
	detector.body_entered.connect(_ao_pisar)


func _physics_process(delta: float) -> void:
	match fase:
		Fase.tremendo:
			_tempo += delta
			# BALANÇO HORIZONTAL RÁPIDO. SENO DÁ UM TREMOR SUAVE SEM
			# PRECISAR DE ANIMAÇÃO DESENHADA.
			sprite.position.x = sin(_tempo * 50.0) * amplitude_tremor
			if _tempo >= aviso:
				_cair()

		Fase.caindo:
			_velocidade_y += gravidade_queda * delta
			position.y += _velocidade_y * delta
			_tempo += delta
			# SOME DEPOIS DE UM TEMPO CAINDO, PRA NÃO DESCER PRA SEMPRE.
			if _tempo >= 2.0:
				_sumir()

		Fase.sumida:
			if tempo_pra_voltar <= 0.0:
				return
			_tempo += delta
			if _tempo >= tempo_pra_voltar:
				_voltar()


func _ao_pisar(corpo: Node) -> void:
	if fase != Fase.parada:
		return
	if not corpo.is_in_group(grupo_do_jogador):
		return
	fase = Fase.tremendo
	_tempo = 0.0


func _cair() -> void:
	fase = Fase.caindo
	_tempo = 0.0
	_velocidade_y = 0.0
	sprite.position.x = 0.0
	# DESLIGA A COLISÃO COM UM FRAME DE ATRASO: MUDAR FORMA DE COLISÃO NO
	# MEIO DO PASSO DE FÍSICA DÁ ERRO NO GODOT.
	forma.set_deferred("disabled", true)
	detector.set_deferred("monitoring", false)
	caiu.emit()


func _sumir() -> void:
	fase = Fase.sumida
	_tempo = 0.0
	visible = false


func _voltar() -> void:
	fase = Fase.parada
	position = _origem
	_velocidade_y = 0.0
	visible = true
	forma.set_deferred("disabled", false)
	detector.set_deferred("monitoring", true)
