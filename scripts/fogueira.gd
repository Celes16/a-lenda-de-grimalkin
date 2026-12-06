extends Node2D
# FOGUEIRA: A CHAMA ANIMADA E A LUZ QUENTE QUE TREMULA.
#
# CENA:
#   Fogueira (Node2D)        <- a origem fica no chão, no centro do fogo
#   ├── Chama (AnimatedSprite2D)
#   └── Luz (PointLight2D)
#
# A LUZ SÓ APARECE DE VERDADE SE A FASE TIVER UM CanvasModulate ESCURECENDO
# O RESTO. SEM ELE, A CENA JÁ ESTÁ CLARA E A LUZ SÓ ESTOURA AS CORES.

## BRILHO MÉDIO DA LUZ.
@export var energia: float = 1.5
## TAMANHO DA LUZ. 1 = 256 PX DE DIÂMETRO, QUE É O TAMANHO DA TEXTURA.
@export var alcance: float = 1.4
## QUANTO O BRILHO SOBE E DESCE.
@export var tremor: float = 0.15

@onready var luz: PointLight2D = $Luz

var _t: float = 0.0


func _ready() -> void:
	# COMEÇA EM UM PONTO ALEATÓRIO: DUAS FOGUEIRAS NA MESMA FASE NÃO
	# TREMULARIAM IGUAIS.
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	# DOIS SENOS COM FREQUÊNCIAS QUE NÃO SE ALINHAM: O RESULTADO NÃO SE REPETE
	# DE FORMA PERCEPTÍVEL, E NÃO PRECISA DE NÚMERO ALEATÓRIO TODO QUADRO,
	# QUE FARIA A LUZ PISCAR EM VEZ DE TREMULAR.
	luz.energy = energia + tremor * (0.6 * sin(_t * 7.3) + 0.4 * sin(_t * 13.1))
	luz.texture_scale = alcance * (1.0 + 0.03 * sin(_t * 5.1))
