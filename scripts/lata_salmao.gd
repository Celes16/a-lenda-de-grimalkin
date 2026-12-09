extends Area2D
# LATA DE SALMÃO JOGADA NO CHÃO. O GRIMALKIN PEGA SÓ DE ENCOSTAR.
#
# COM A BOLSA CHEIA (Estado.MAX_LATAS) A LATA FICA ONDE ESTÁ E MOSTRA
# "CHEIO". O JOGADOR PODE COMER UMA (TECLA I) E PEGAR ESTA EM SEGUIDA.
#
# CENA:
#   LataSalmao (Area2D)        <- camada 0, máscara 2 (só sente o jogador)
#   ├── Sprite2D
#   ├── CollisionShape2D
#   └── Aviso (Label)          <- "cheio", nasce escondido

## QUANTOS PIXELS ELA SOBE E DESCE. O MOVIMENTO É O QUE FAZ UM OBJETO DE
## 14 PX SER NOTADO NO MEIO DO CENÁRIO.
@export var flutuar: float = 2.0
@export var grupo_do_jogador: String = "Player"

var _t: float = 0.0
var _pegou: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var aviso: Label = $Aviso


func _ready() -> void:
	aviso.visible = false
	# CADA LATA COMEÇA NUM PONTO DIFERENTE DA OSCILAÇÃO. TODAS SUBINDO JUNTAS
	# PARECEM PRESAS NO MESMO FIO.
	_t = randf() * TAU


func _physics_process(delta: float) -> void:
	if _pegou:
		return
	_t += delta * 3.0
	sprite.position.y = sin(_t) * flutuar

	# CHECA A SOBREPOSIÇÃO A CADA QUADRO EM VEZ DE USAR body_entered: QUEM
	# ESTÁ PARADO EM CIMA DA LATA COM A BOLSA CHEIA E COME UMA LATA PRECISA
	# CONSEGUIR PEGAR ESTA SEM SAIR E ENTRAR DE NOVO.
	var encostado := false
	for c in get_overlapping_bodies():
		if c.is_in_group(grupo_do_jogador):
			encostado = true
			break
	# O AVISO "CHEIO" FICA ACESO SÓ ENQUANTO O GRIMALKIN ESTÁ EM CIMA DA LATA.
	if not encostado:
		aviso.visible = false
		return
	if not _tentar_pegar():
		aviso.visible = true


# DEVOLVE true SE A LATA FOI PEGA.
func _tentar_pegar() -> bool:
	if not Estado.ganhar_lata():
		return false
	_pegou = true
	set_deferred("monitoring", false)
	aviso.visible = false
	# SOBE E SOME. O JOGADOR VÊ PRA ONDE A LATA FOI ANTES DE ELA DESAPARECER.
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(sprite, "position:y", sprite.position.y - 14.0, 0.25)
	t.tween_property(sprite, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(queue_free)
	return true
