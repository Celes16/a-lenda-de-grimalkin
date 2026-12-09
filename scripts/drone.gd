@tool
extends Area2D
# DRONE DO VERMIS: SOBE E DESCE NUM TRECHO FIXO E MACHUCA QUEM ENCOSTA.
#
# NÃO PERSEGUE E NÃO PODE SER DESTRUÍDO. É UM OBSTÁCULO DE TEMPO: O JOGADOR
# OBSERVA O RITMO E PULA QUANDO ELE ESTÁ LONGE DO CAMINHO.
#
# @tool SÓ PRA DESENHAR NO EDITOR A LINHA POR ONDE ELE VAI PASSAR. TODO O
# MOVIMENTO FICA DESLIGADO DENTRO DO EDITOR (Engine.is_editor_hint()).
#
# CENA:
#   Drone (Area2D)            <- camada 0, máscara 2 (só sente o jogador)
#   ├── AnimatedSprite2D
#   └── CollisionShape2D

## QUANTOS PIXELS ELE SOBE E DESCE A PARTIR DO PONTO ONDE FOI COLOCADO.
@export var amplitude: float = 28.0:
	set(v):
		amplitude = v
		queue_redraw()
## SEGUNDOS PARA UMA SUBIDA E UMA DESCIDA COMPLETAS.
@export var periodo: float = 2.4
## EM QUE PONTO DO CICLO ELE COMEÇA, DE 0 A 1. DOIS DRONES LADO A LADO COM
## FASES DIFERENTES NÃO SOBEM JUNTOS.
@export_range(0.0, 1.0) var fase: float = 0.0
@export var dano: int = 1
@export var grupo_do_jogador: String = "Player"

var _origem: Vector2
var _t: float = 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_origem = position
	_t = fase * periodo
	_mover()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	_mover()
	_dano_por_contato()


# SENO E NÃO VAI-E-VOLTA EM LINHA RETA: ELE DESACELERA NAS PONTAS E FICA UM
# INSTANTE QUASE PARADO LÁ, E É NESSE INSTANTE QUE O JOGADOR LÊ O RITMO.
func _mover() -> void:
	position.y = _origem.y + amplitude * sin(TAU * _t / periodo)


# CHECADO TODO PASSO DE FÍSICA, COMO NO ZUMBI E NOS ESPINHOS. A
# INVULNERABILIDADE DO GRIMALKIN DEPOIS DO GOLPE IMPEDE DANO TODO QUADRO.
func _dano_por_contato() -> void:
	for c in get_overlapping_bodies():
		if c.is_in_group(grupo_do_jogador) and c.has_method("receber_dano"):
			c.receber_dano(dano, global_position.x)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var cor := Color(1, 0.3, 0.35, 0.6)
	draw_line(Vector2(0, -amplitude), Vector2(0, amplitude), cor, 1.0)
	draw_line(Vector2(-4, -amplitude), Vector2(4, -amplitude), cor, 1.0)
	draw_line(Vector2(-4, amplitude), Vector2(4, amplitude), cor, 1.0)
