class_name Escudo
extends Node2D
# BOLHA DO AMULETO (TECLA K). CRIADA PELO Player.gd, SEGUE O GRIMALKIN E SOME
# SOZINHA DEPOIS DE duracao SEGUNDOS.
#
# DENTRO DO RAIO:
#   - O GRIMALKIN NÃO LEVA DANO (O Player.gd PERGUNTA protegido());
#   - LASER É DESFEITO ASSIM QUE ENTRA;
#   - ZUMBI EM PÉ É EMPURRADO PRA FORA, SEM PERDER VIDA;
#   - GATINHO CURADO NÃO SE ASSUSTA (O gato_salvo.gd PERGUNTA protege()).
#
# O RAIO PADRÃO (48 PX) COBRE O GRIMALKIN E UM GATINHO ANDANDO AO LADO DELE.
# A DISTÂNCIA É MEDIDA DO CENTRO DA BOLHA ATÉ A ORIGEM DE CADA COISA.
#
# CENA:
#   Escudo (Node2D)
#   └── Bolha (AnimatedSprite2D)   <- 4 QUADROS DE 100 x 100 PX, EM LOOP

## ALCANCE DA PROTEÇÃO, EM PIXELS. A ARTE TEM RAIO 48: MUDANDO ESTE NÚMERO,
## A BOLHA É ESTICADA PRA ACOMPANHAR, ENTÃO O DESENHO SEMPRE MOSTRA O ALCANCE REAL.
@export var raio: float = 48.0
## SEGUNDOS DE PROTEÇÃO POR CARGA.
@export var duracao: float = 6.0
## NOS ÚLTIMOS SEGUNDOS A BOLHA PISCA. SEM O AVISO, ELA SUMIRIA DE REPENTE
## NO MEIO DE UMA TRAVESSIA E O JOGADOR NÃO TERIA COMO SE PREPARAR.
@export var aviso_fim: float = 1.5

const RAIO_DA_ARTE := 48.0

## QUEM A BOLHA SEGUE. PREENCHIDO PELO Player.gd ANTES DO add_child.
var alvo: Node2D = null

var _t: float = 0.0

@onready var bolha: AnimatedSprite2D = $Bolha


func _ready() -> void:
	add_to_group("escudo")
	# NA FRENTE DOS GATOS E DOS INIMIGOS. A BOLHA É QUASE TRANSPARENTE, ENTÃO
	# NÃO ESCONDE NADA, E POR CIMA FICA CLARO QUEM ESTÁ DENTRO.
	z_index = 5
	_seguir()
	# NASCE PEQUENA E CRESCE EM 0,15 s. APARECER JÁ PRONTA NÃO LÊ COMO "ATIVEI
	# ALGUMA COISA", E O JOGADOR PRECISA VER QUE A TECLA FUNCIONOU.
	var escala := raio / RAIO_DA_ARTE
	bolha.scale = Vector2.ONE * escala * 0.3
	create_tween().tween_property(bolha, "scale", Vector2.ONE * escala, 0.15)


func _physics_process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		queue_free()
		return
	_seguir()

	_t += delta
	if _t >= duracao:
		queue_free()
		return

	var restante := duracao - _t
	if restante <= aviso_fim:
		# PISCA CADA VEZ MAIS RÁPIDO PERTO DO FIM.
		var ritmo := 8.0 if restante > aviso_fim * 0.5 else 16.0
		bolha.visible = int(_t * ritmo) % 2 == 0

	_desfazer_lasers()
	_afastar_zumbis()


## true SE O PONTO ESTÁ DENTRO DESTA BOLHA.
func cobre(pos: Vector2) -> bool:
	return global_position.distance_to(pos) <= raio


## true SE ALGUMA BOLHA ATIVA COBRE O PONTO. static PRA SER CHAMADA DE QUALQUER
## SCRIPT SEM PRECISAR DE REFERÊNCIA À BOLHA: Escudo.protege(get_tree(), pos).
static func protege(arvore: SceneTree, pos: Vector2) -> bool:
	for e in arvore.get_nodes_in_group("escudo"):
		if e.has_method("cobre") and e.cobre(pos):
			return true
	return false


# ──────────────────────────────────────────────── efeitos

func _seguir() -> void:
	if alvo.has_method("centro"):
		global_position = alvo.centro()
	else:
		global_position = alvo.global_position


func _desfazer_lasers() -> void:
	for l in get_tree().get_nodes_in_group("laser"):
		if cobre(l.global_position):
			if l.has_method("desfazer"):
				l.desfazer()
			else:
				l.queue_free()


func _afastar_zumbis() -> void:
	for z in get_tree().get_nodes_in_group("zumbi"):
		if not z.has_method("repelir"):
			continue
		if cobre(z.global_position):
			z.repelir(global_position.x)
