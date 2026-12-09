extends Area2D
# TIRO DO ROBÔ. ANDA EM LINHA RETA NA DIREÇÃO EM QUE FOI DISPARADO.
#
# ATRAVESSA AS PLATAFORMAS E SÓ PARA NO CHÃO DE TILES, NO GRIMALKIN, NUM
# GATINHO CURADO OU NA BOLHA DO ESCUDO. SE AS PLATAFORMAS PARASSEM O LASER, UM
# ROBÔ EM CIMA DE UMA PLATAFORMA ATIRANDO PRA BAIXO ACERTARIA A PRÓPRIA
# PLATAFORMA NO PRIMEIRO QUADRO.
#
# CENA:
#   Laser (Area2D)            <- camada 0, máscara 1 + 2 (chão e jogador)
#   ├── AnimatedSprite2D
#   └── CollisionShape2D

## PREENCHIDOS PELO ROBÔ ANTES DE ADICIONAR O LASER NA CENA.
var direcao: Vector2 = Vector2.RIGHT
var velocidade: float = 140.0
var dano: int = 1

## SEGUNDOS ATÉ ELE SUMIR SOZINHO, SE NÃO ACERTAR NADA.
@export var duracao: float = 3.0
@export var grupo_do_jogador: String = "Player"
## DISTÂNCIA, EM PIXELS, ATÉ A ORIGEM DE UM GATINHO CURADO PRA CONTAR COMO
## ACERTO. OS GATINHOS FICAM NA CAMADA 0 (NÃO COLIDEM COM NADA ALÉM DO CHÃO),
## ENTÃO A ÁREA DO LASER NÃO OS ENXERGA: O ACERTO É MEDIDO POR DISTÂNCIA.
@export var raio_gatinho: float = 9.0
## SEGUNDOS EM QUE O LASER ATRAVESSA OS TILES LOGO DEPOIS DE SAIR DO CANO.
## O ROBÔ DA FLORESTA 2 FICA EM CIMA DE UMA PLATAFORMA DE TILE, E O TIRO PRO
## CHÃO NASCIA EM CIMA DA BEIRADA DELA: SEM ESTA FOLGA, METADE DOS TIROS
## MORRIA NA PRÓPRIA PLATAFORMA DO ROBÔ.
@export var folga_tiles: float = 0.15

var _vivo: float = 0.0
var _desfeito: bool = false


func _ready() -> void:
	# A BOLHA DO ESCUDO PROCURA OS LASERS POR ESTE GRUPO.
	add_to_group("laser")
	rotation = direcao.angle()
	body_entered.connect(_ao_tocar)


func _physics_process(delta: float) -> void:
	if _desfeito:
		return
	# A PRÓPRIA BALA PERGUNTA SE ENTROU NUMA BOLHA, ALÉM DA BOLHA PROCURAR AS
	# BALAS: UM TIRO QUE NASCE DENTRO DELA (RATO OU MINI ROBÔ ENCOSTADO NO
	# GRIMALKIN) PODERIA ACERTAR ANTES DE A BOLHA RODAR O QUADRO DELA.
	if Escudo.protege(get_tree(), global_position):
		desfazer()
		return
	position += direcao * velocidade * delta
	_vivo += delta
	if _vivo >= duracao:
		queue_free()
		return
	_checar_gatinhos()


## APAGA O LASER COM UM CLARÃO CURTO. CHAMADO PELA BOLHA DO ESCUDO.
## SUMIR SECO NÃO MOSTRAVA QUE A BOLHA SEGUROU O TIRO.
func desfazer() -> void:
	if _desfeito:
		return
	_desfeito = true
	remove_from_group("laser")
	set_deferred("monitoring", false)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "scale", Vector2(0.3, 2.5), 0.12)
	t.tween_property(self, "modulate", Color(1.8, 2.0, 2.0, 0.0), 0.12)
	t.chain().tween_callback(queue_free)


func _ao_tocar(corpo: Node) -> void:
	if _desfeito:
		return
	if corpo.is_in_group(grupo_do_jogador):
		# DENTRO DA BOLHA O TIRO SE DESFAZ EM VEZ DE MACHUCAR.
		if Escudo.protege(get_tree(), global_position):
			desfazer()
			return
		if corpo.has_method("receber_dano"):
			# DEFERIDO: ESTE SINAL CHEGA NO MEIO DA CHECAGEM DE COLISÕES, E O
			# DANO DESLIGA A Hitbox DO GRIMALKIN, O QUE O GODOT NÃO DEIXA
			# FAZER NESSA HORA.
			corpo.call_deferred("receber_dano", dano, global_position.x)
		queue_free()
	elif corpo is TileMapLayer and _vivo >= folga_tiles:
		queue_free()


# O GATINHO ATINGIDO SE ASSUSTA E RECUA, COMO QUANDO UM ZUMBI CHEGA PERTO.
# GATINHO DENTRO DA BOLHA É IGNORADO: A BOLHA DESFAZ O LASER NO QUADRO EM QUE
# ELE ENTRA NO RAIO, MAS UM GATO NA BEIRA DA BOLHA SERIA ATINGIDO ANTES.
func _checar_gatinhos() -> void:
	for g in get_tree().get_nodes_in_group("gato_salvo"):
		if not g.has_method("atingido_por_laser"):
			continue
		if g.global_position.distance_to(global_position) > raio_gatinho:
			continue
		if Escudo.protege(get_tree(), g.global_position):
			continue
		g.atingido_por_laser(global_position.x)
		queue_free()
		return
