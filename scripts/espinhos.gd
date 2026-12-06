extends Area2D
# ESPINHOS NO CHÃO. CAUSAM DANO E EMPURRAM O GRIMALKIN PRA CIMA.
#
# A COLISÃO É DECIDIDA PELO QUADRO QUE ESTÁ NA TELA, NÃO POR UM TIMER
# PRÓPRIO. COM DOIS RELÓGIOS SEPARADOS (ANIMAÇÃO + SCRIPT) ELES NUNCA
# FICAM ALINHADOS, E O JOGADOR LEVA DANO COM OS ESPINHOS ABAIXADOS.
#
# CENA:
#   Espinhos (Area2D)
#   ├── AnimatedSprite2D   <- UMA animação em loop com o ciclo completo,
#   │                         com Autoplay ligado
#   └── CollisionShape2D   <- RETÂNGULO BAIXO, SÓ NAS PONTAS DOS ESPINHOS

@export_group("Perigo")
## MARCADO: ESPINHOS PERMANENTES. IGNORA OS QUADROS ABAIXO.
@export var sempre_ativo: bool = false
## PRIMEIRO QUADRO EM QUE OS ESPINHOS JÁ MACHUCAM.
## CONTE A PARTIR DE 0 NO PAINEL DO SpriteFrames.
@export var frame_inicio: int = 2
## ÚLTIMO QUADRO PERIGOSO. DEPOIS DELE A COLISÃO DESLIGA.
@export var frame_fim: int = 6

@export_group("Dano")
@export var dano: int = 1
## EMPURRÃO PRA CIMA AO ENCOSTAR. SEM ISSO O JOGADOR FICA GRUDADO EM CIMA
## DOS ESPINHOS LEVANDO DANO EM SEQUÊNCIA ATÉ MORRER.
@export var impulso: float = 220.0
@export var grupo_do_jogador: String = "Player"

var _perigoso_agora: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var forma: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	# NÃO LIGA MAIS O body_entered: A VERIFICAÇÃO POR FRAME JÁ COBRE
	# QUEM ENTRA E QUEM JÁ ESTAVA DENTRO.
	pass


func _process(_delta: float) -> void:
	# LÊ O QUADRO EXIBIDO AGORA. ZERO ATRASO ENTRE IMAGEM E DANO,
	# PORQUE NÃO HÁ COLISÃO SENDO LIGADA E DESLIGADA NO MEIO DO CAMINHO.
	var perigoso := sempre_ativo
	if not sempre_ativo:
		var f := anim.frame
		perigoso = f >= frame_inicio and f <= frame_fim

	if not perigoso:
		return

	# QUEM ESTIVER EM CIMA LEVA DANO. A INVULNERABILIDADE DE 0,9s DO
	# GRIMALKIN É O QUE IMPEDE ISSO DE DRENAR A VIDA TODO FRAME.
	for corpo in get_overlapping_bodies():
		_ao_encostar(corpo)
		



func _ao_encostar(corpo: Node) -> void:
	if not corpo.is_in_group(grupo_do_jogador):
		return
	if corpo.has_method("receber_dano"):
		# PASSA A PRÓPRIA POSIÇÃO X: O EMPURRÃO HORIZONTAL DO receber_dano
		# JOGA O GRIMALKIN PRO LADO DE FORA DOS ESPINHOS.
		corpo.receber_dano(dano, global_position.x)
	if "velocity" in corpo:
		corpo.velocity.y = -impulso
