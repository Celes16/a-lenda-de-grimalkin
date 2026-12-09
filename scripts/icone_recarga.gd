@tool
extends Control
# ÍCONE DO ESCUDO NA HUD, COM A RECARGA DO AMULETO.
#
# PRONTO: O ÍCONE NORMAL.
# BOLHA ATIVA: O ÍCONE ACESO (MAIS CLARO), PRA MOSTRAR QUE UMA CARGA ESTÁ EM USO.
# RECARREGANDO: O ÍCONE FICA TRANSLÚCIDO E VAI SE ENCHENDO DE BAIXO PRA CIMA,
# COMO UM COPO RECEBENDO ÁGUA. A LINHA DE CIMA DA PARTE CHEIA É MAIS CLARA
# (A SUPERFÍCIE DA ÁGUA). QUANDO ENCHE, O ÍCONE PISCA UMA VEZ: PRONTO DE NOVO.
#
# QUEM ATUALIZA OS VALORES É O hud.gd, LENDO O Player A CADA QUADRO.
# O DESENHO É FEITO AQUI EM _draw(), E NÃO COM DOIS TextureRect SOBREPOSTOS,
# PORQUE SÓ ASSIM DÁ PRA RECORTAR A IMAGEM PELA ALTURA SEM DISTORCER.
# A ALTURA CHEIA É ARREDONDADA PRA PIXEL INTEIRO: O ÍCONE TEM 7 PX DE ALTURA,
# ENTÃO A ÁGUA SOBE UMA LINHA A CADA ~0,7 s, NO RITMO DA PIXEL ART DO JOGO.

## A IMAGEM DO ÍCONE (sprites/ui/icone_escudo.png).
@export var textura: Texture2D:
	set(v):
		textura = v
		queue_redraw()
## QUANTO O ÍCONE APARECE QUANDO ESTÁ VAZIO. 0,3 AINDA DEIXA VER O DESENHO,
## ENTÃO O JOGADOR SABE QUE O ÍCONE CONTINUA ALI, SÓ RECARREGANDO.
@export_range(0.0, 1.0) var opacidade_vazio: float = 0.3

const COR_ACESO := Color(1.6, 2.0, 2.0)
const COR_SUPERFICIE := Color(1.5, 1.8, 1.8)
## SEGUNDOS DO PISCAR QUANDO A RECARGA TERMINA.
const TEMPO_PRONTO := 0.25

## DE 0.0 (VAZIO) A 1.0 (CHEIO).
var cheio: float = 1.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		# ACABOU DE ENCHER: LIGA O PISCAR DE "PRONTO".
		if cheio < 1.0 and v >= 1.0:
			_pronto = TEMPO_PRONTO
		if v != cheio:
			cheio = v
			queue_redraw()
## true ENQUANTO A BOLHA EXISTE.
var aceso: bool = false:
	set(v):
		if v != aceso:
			aceso = v
			queue_redraw()

var _pronto: float = 0.0


func _process(delta: float) -> void:
	if _pronto > 0.0:
		_pronto = maxf(_pronto - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	if textura == null:
		return
	var tam := textura.get_size()

	if aceso:
		draw_texture(textura, Vector2.ZERO, COR_ACESO)
		return

	if cheio >= 1.0:
		var cor := COR_ACESO if _pronto > 0.0 else Color.WHITE
		draw_texture(textura, Vector2.ZERO, cor)
		return

	# FUNDO TRANSLÚCIDO: O COPO VAZIO.
	draw_texture(textura, Vector2.ZERO, Color(1, 1, 1, opacidade_vazio))

	# PARTE CHEIA, DE BAIXO PRA CIMA, EM PIXELS INTEIROS.
	var altura := int(floor(cheio * tam.y))
	if altura <= 0:
		return
	var topo := tam.y - altura
	var origem := Rect2(0, topo, tam.x, altura)
	draw_texture_rect_region(textura, Rect2(Vector2(0, topo), Vector2(tam.x, altura)), origem)
	# SUPERFÍCIE DA ÁGUA: A PRIMEIRA LINHA DA PARTE CHEIA, MAIS CLARA.
	draw_texture_rect_region(textura, Rect2(Vector2(0, topo), Vector2(tam.x, 1)),
		Rect2(0, topo, tam.x, 1), COR_SUPERFICIE)
