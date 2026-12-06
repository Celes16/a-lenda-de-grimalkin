extends AnimatableBody2D
# PLATAFORMA MÓVEL. VAI E VOLTA ENTRE DOIS PONTOS.
#
# AnimatableBody2D CARREGA QUEM ESTÁ EM CIMA. COM StaticBody2D O
# GRIMALKIN FICARIA PARADO NO AR ENQUANTO ELA ANDA EMBAIXO DELE.
#
# CENA:
#   PlataformaMovel (AnimatableBody2D)
#   ├── Sprite2D
#   └── CollisionShape2D

## DESLOCAMENTO EM PIXELS A PARTIR DA POSIÇÃO DA CENA.
## (96, 0) VAI E VOLTA NA HORIZONTAL; (0, -64) SOBE E DESCE.
@export var deslocamento: Vector2 = Vector2(96, 0)
@export var velocidade: float = 40.0
## SEGUNDOS PARADA EM CADA PONTA. DÁ TEMPO DO JOGADOR SUBIR SEM CORRER.
@export var pausa_nas_pontas: float = 0.5
## COMEÇA INDO PRO DESTINO OU VOLTANDO. ÚTIL PRA DUAS PLATAFORMAS
## ALTERNAREM EM VEZ DE ANDAREM JUNTAS.
@export var comeca_invertida: bool = false

var _inicio: Vector2
var _fim: Vector2
var _indo: bool = true
var _pausa: float = 0.0


func _ready() -> void:
	_inicio = position
	_fim = position + deslocamento
	if comeca_invertida:
		position = _fim
		_indo = false


func _physics_process(delta: float) -> void:
	if _pausa > 0.0:
		_pausa -= delta
		return

	var alvo := _fim if _indo else _inicio
	# move_toward RESPEITA A VELOCIDADE E NUNCA PASSA DO ALVO,
	# ENTÃO A PLATAFORMA NÃO TREME NA CHEGADA.
	position = position.move_toward(alvo, velocidade * delta)

	if position.is_equal_approx(alvo):
		_indo = not _indo
		_pausa = pausa_nas_pontas
