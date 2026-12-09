extends Area2D
# FRASCO DE LUZ: DEVOLVE UMA CARGA DO AMULETO (UMA BOLHA A MAIS NO K).
# ESPALHADOS PELO PARKOUR DO CASTELO PRA O GRIMALKIN CHEGAR À LUTA COM O
# FERRUGEM COM BOLHAS SOBRANDO. PEGA SÓ DE ENCOSTAR, COMO A LATA DE SALMÃO.
#
# CENA:
#   CargaEscudo (Area2D)       <- camada 0, máscara 2 (só sente o jogador)
#   ├── AnimatedSprite2D       <- dois quadros: a luz pulsando
#   ├── CollisionShape2D
#   └── Aviso (Label)          <- "+1" que sobe quando pega

@export var flutuar: float = 2.0
@export var grupo_do_jogador: String = "Player"

var _t: float = 0.0
var _pegou: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var aviso: Label = $Aviso


func _ready() -> void:
	aviso.visible = false
	_t = randf() * TAU


func _physics_process(delta: float) -> void:
	if _pegou:
		return
	_t += delta * 3.0
	sprite.position.y = sin(_t) * flutuar
	for c in get_overlapping_bodies():
		if c.is_in_group(grupo_do_jogador):
			_pegar()
			return


func _pegar() -> void:
	# NO LIMITE DE CARGAS O FRASCO FICA ONDE ESTÁ (O MESMO JEITO DA LATA).
	if not Estado.ganhar_escudo():
		return
	_pegou = true
	set_deferred("monitoring", false)
	# O "+1" SOBE ENQUANTO O FRASCO SOME: É O QUE DIZ AO JOGADOR QUE O FRASCO
	# VIROU UMA BOLHA, E NÃO UMA POÇÃO NEM UMA LATA.
	aviso.visible = true
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(sprite, "position:y", sprite.position.y - 14.0, 0.25)
	t.tween_property(sprite, "modulate:a", 0.0, 0.25)
	t.tween_property(aviso, "position:y", aviso.position.y - 12.0, 0.7)
	t.tween_property(aviso, "modulate:a", 0.0, 0.7).set_delay(0.3)
	t.chain().tween_callback(queue_free)
