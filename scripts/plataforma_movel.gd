@tool
extends AnimatableBody2D
# PLATAFORMA MÓVEL. VAI E VOLTA ENTRE DOIS PONTOS.
#
# AnimatableBody2D CARREGA QUEM ESTÁ EM CIMA. COM StaticBody2D O
# GRIMALKIN FICARIA PARADO NO AR ENQUANTO ELA ANDA EMBAIXO DELE.
#
# O MESMO SCRIPT FAZ AS TRÊS DIREÇÕES, SÓ MUDA O deslocamento:
#   (96, 0)    HORIZONTAL
#   (0, -64)   VERTICAL (SOBE E DESCE)
#   (80, -48)  DIAGONAL
#
# @tool SÓ PRA DESENHAR NO EDITOR A LINHA DO PERCURSO E ONDE A PLATAFORMA
# PARA NA OUTRA PONTA. O MOVIMENTO FICA DESLIGADO DENTRO DO EDITOR.
#
# CENA:
#   PlataformaMovel (AnimatableBody2D)
#   ├── Sprite2D (ou AnimatedSprite2D)
#   └── CollisionShape2D

## DESLOCAMENTO EM PIXELS A PARTIR DA POSIÇÃO DA CENA.
## (96, 0) VAI E VOLTA NA HORIZONTAL; (0, -64) SOBE E DESCE.
@export var deslocamento: Vector2 = Vector2(96, 0):
	set(v):
		deslocamento = v
		queue_redraw()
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
	if Engine.is_editor_hint():
		return
	_inicio = position
	_fim = position + deslocamento
	if comeca_invertida:
		position = _fim
		_indo = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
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


func _draw() -> void:
	if not Engine.is_editor_hint() or deslocamento == Vector2.ZERO:
		return
	var cor := Color(1, 0.85, 0.3, 0.7)
	draw_line(Vector2.ZERO, deslocamento, cor, 1.0)
	# CONTORNO DA PLATAFORMA NA OUTRA PONTA, PELO TAMANHO DA COLISÃO.
	var forma := get_node_or_null("CollisionShape2D")
	if forma and forma.shape is RectangleShape2D:
		var t: Vector2 = forma.shape.size
		draw_rect(Rect2(deslocamento + forma.position - t / 2.0, t), cor, false, 1.0)
