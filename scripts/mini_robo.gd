extends CharacterBody2D
# MINI ROBÔ QUE O FERRUGEM CHAMA NA LUTA. CAI DA ESCOTILHA DO TETO, ANDA ATÉ
# UMA DISTÂNCIA DO GRIMALKIN E ATIRA LASERS PEQUENOS (O MESMO laser.tscn: A
# BOLHA DO ESCUDO SEGURA). ANTES DE CADA TIRO O OLHO PISCA. UM GOLPE QUEBRA.
#
# NÃO MACHUCA POR CONTATO: NUM SALÃO PEQUENO, COM O FERRUGEM BATENDO DE PERTO,
# ENCOSTAR SEM QUERER NUM ROBÔ SERIA DANO DEMAIS.
#
# CENA:
#   MiniRobo (CharacterBody2D)  <- camada 3 (inimigos), máscara 1 (chão)
#   ├── AnimatedSprite2D
#   ├── CollisionShape2D
#   └── Cano (Marker2D)

enum Fase { caindo, andando, mirando, quebrado }

@export var velocidade: float = 38.0
## ELE PARA ENTRE ESTAS DISTÂNCIAS DO GRIMALKIN PRA ATIRAR.
@export var distancia_minima: float = 60.0
@export var distancia_maxima: float = 120.0
@export var tempo_mira: float = 0.6
@export var intervalo: float = 2.2
@export var velocidade_tiro: float = 120.0
@export var cena_tiro: PackedScene

var fase: Fase = Fase.caindo
var direcao: int = 1
var _t: float = 0.0
var _espera: float = 0.8
var _cano_x: float = 6.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var cano: Marker2D = $Cano


func _enter_tree() -> void:
	add_to_group("mini_robo")


func _ready() -> void:
	_cano_x = absf(cano.position.x)
	anim.play(&"andar")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_t += delta
	_espera -= delta
	var p := _jogador()
	match fase:
		Fase.caindo:
			velocity.x = 0.0
			if is_on_floor():
				fase = Fase.andando
		Fase.andando:
			if p == null:
				velocity.x = 0.0
			else:
				var dx: float = _x_do(p) - global_position.x
				_encarar(dx)
				var dist := absf(dx)
				if dist > distancia_maxima:
					velocity.x = direcao * velocidade
				elif dist < distancia_minima:
					velocity.x = -direcao * velocidade
				else:
					velocity.x = 0.0
				anim.play(&"andar" if velocity.x != 0.0 else &"mirando")
				if _espera <= 0.0 and dist <= distancia_maxima + 20.0:
					fase = Fase.mirando
					_t = 0.0
					velocity.x = 0.0
		Fase.mirando:
			velocity.x = 0.0
			anim.play(&"mirando")
			# O OLHO PISCA RÁPIDO: É O AVISO DO TIRO.
			anim.modulate = Color(1.6, 1.0, 1.0) if int(_t * 16.0) % 2 == 0 else Color.WHITE
			if _t >= tempo_mira:
				anim.modulate = Color.WHITE
				_atirar(p)
				fase = Fase.andando
				_espera = intervalo
		Fase.quebrado:
			velocity.x = 0.0
			if _t >= 0.9:
				queue_free()
	move_and_slide()


func _atirar(p: Node2D) -> void:
	if p == null or cena_tiro == null:
		return
	var l = cena_tiro.instantiate()
	var alvo: Vector2 = p.centro() if p.has_method("centro") else p.global_position
	l.direcao = (alvo - cano.global_position).normalized()
	l.velocidade = velocidade_tiro
	l.dano = 1
	get_tree().current_scene.add_child(l)
	l.global_position = cano.global_position


func receber_dano(_qtd: int, _origem_x: float = INF) -> void:
	quebrar()


## TAMBÉM CHAMADO PELA ARENA QUANDO O FERRUGEM CAI: OS ROBÔS QUEBRAM JUNTO.
func quebrar() -> void:
	if fase == Fase.quebrado:
		return
	fase = Fase.quebrado
	_t = 0.0
	anim.modulate = Color.WHITE
	anim.play(&"quebrado")
	collision_layer = 0


func esta_quebrado() -> bool:
	return fase == Fase.quebrado


func _jogador() -> Node2D:
	var j := get_tree().get_nodes_in_group("Player")
	return j[0] if not j.is_empty() else null


func _x_do(p: Node2D) -> float:
	return p.centro_x() if p.has_method("centro_x") else p.global_position.x


func _encarar(dx: float) -> void:
	var d := 1 if dx >= 0.0 else -1
	if d != direcao:
		direcao = d
		anim.flip_h = direcao < 0
		cano.position.x = _cano_x * direcao
