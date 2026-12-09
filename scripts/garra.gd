extends Area2D
# A GARRA DO FERRUGEM, PRESA NA CORRENTE. SAI RETA NA ALTURA DO PEITO.
#   INDO     -> AVANÇA ATÉ O ALCANCE OU A PAREDE DO SALÃO;
#   VOLTANDO -> NÃO PEGOU NADA: VOLTA PRA MÃO E SOME;
#   PRESA    -> PEGOU O GRIMALKIN: QUEM MEXE NELA AGORA É O FERRUGEM (O PUXÃO).
# A CORRENTE É DESENHADA EM _draw() DA GARRA ATÉ A MÃO, ELO POR ELO.
# NÃO ESTÁ NO GRUPO "laser": A BOLHA DO ESCUDO NÃO SEGURA A GARRA.
#
# CENA:
#   Garra (Area2D)            <- camada 0, máscara 2 (só o jogador)
#   ├── AnimatedSprite2D      <- "aberta" e "fechada"
#   └── CollisionShape2D

enum Fase { indo, voltando, presa }

## PREENCHIDOS PELO FERRUGEM ANTES DE ADICIONAR NA CENA.
var dono: Node2D = null
var direcao: int = 1

@export var velocidade: float = 290.0
@export var velocidade_volta: float = 340.0
@export var alcance: float = 240.0

const COR_ELO := Color(0.59, 0.59, 0.66)
const COR_ELO_ESCURO := Color(0.42, 0.42, 0.49)

var fase: Fase = Fase.indo
var _andou: float = 0.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	anim.flip_h = direcao < 0
	anim.play(&"aberta")
	body_entered.connect(_ao_tocar)


func _physics_process(delta: float) -> void:
	if dono == null or not is_instance_valid(dono):
		queue_free()
		return
	match fase:
		Fase.indo:
			var passo := velocidade * delta
			global_position.x += direcao * passo
			_andou += passo
			var fora: bool = global_position.x <= dono.arena_min_x - 16.0 or global_position.x >= dono.arena_max_x + 16.0
			if _andou >= alcance or fora:
				fase = Fase.voltando
		Fase.voltando:
			var mao: Vector2 = dono.get_node("Mao").global_position
			global_position = global_position.move_toward(mao, velocidade_volta * delta)
			if global_position.distance_to(mao) < 4.0:
				queue_free()
				return
	queue_redraw()


func _ao_tocar(corpo: Node) -> void:
	if fase != Fase.indo or not corpo.is_in_group("Player"):
		return
	fase = Fase.presa
	anim.play(&"fechada")
	dono.garra_acertou(corpo)


func _draw() -> void:
	if dono == null or not is_instance_valid(dono):
		return
	var mao: Vector2 = to_local(dono.get_node("Mao").global_position)
	var comprimento := mao.length()
	if comprimento < 2.0:
		return
	var dir := mao / comprimento
	var i := 0
	var d := 6.0
	while d < comprimento:
		var ponto := (dir * d).round()
		draw_rect(Rect2(ponto - Vector2(1.5, 1), Vector2(3, 2)), COR_ELO if i % 2 == 0 else COR_ELO_ESCURO)
		d += 3.0
		i += 1
