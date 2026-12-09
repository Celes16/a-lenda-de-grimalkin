@tool
extends Control
# BARRA DE VIDA DA LUTA COM O FERRUGEM, NO ESTILO DOS JOGOS DE LUTA: COMPRIDA,
# NO ALTO DA TELA, E COM UM "RASTRO" LARANJA QUE ESVAZIA DEVAGAR DEPOIS DE CADA
# GOLPE. O RASTRO MOSTRA O TAMANHO DO GOLPE QUE ACABOU DE ENTRAR.
# A PARTE CHEIA FICA PRESA NA BORDA DE FORA DA TELA: A BARRA DO GRIMALKIN
# ESVAZIA PRA ESQUERDA E A DO FERRUGEM PRA DIREITA, AS DUAS EM DIREÇÃO AO MEIO.

@export var lado_direito: bool = false:
	set(v):
		lado_direito = v
		queue_redraw()
@export var cor_cheia: Color = Color(0.93, 0.82, 0.25)
@export var cor_rastro: Color = Color(0.94, 0.55, 0.24)
@export var cor_fundo: Color = Color(0.35, 0.06, 0.09)
@export var cor_borda: Color = Color(0.13, 0.09, 0.14)

## SEGUNDOS ATÉ O RASTRO COMEÇAR A DESCER.
const ESPERA_RASTRO := 0.35
## QUANTO O RASTRO DESCE POR SEGUNDO (FRAÇÃO DA BARRA).
const VELOCIDADE_RASTRO := 0.7

var valor: float = 1.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if v < valor:
			_espera = ESPERA_RASTRO
		valor = v
		if rastro < valor:
			rastro = valor
		queue_redraw()
var rastro: float = 1.0
var _espera: float = 0.0


func _process(delta: float) -> void:
	if rastro <= valor:
		return
	if _espera > 0.0:
		_espera -= delta
		return
	rastro = maxf(rastro - VELOCIDADE_RASTRO * delta, valor)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(-1, -1, w + 2, h + 2), cor_borda)
	draw_rect(Rect2(0, 0, w, h), cor_fundo)
	draw_rect(_parte(rastro, w, h), cor_rastro)
	draw_rect(_parte(valor, w, h), cor_cheia)
	# BRILHO NA LINHA DE CIMA DA PARTE CHEIA.
	var r := _parte(valor, w, h)
	if r.size.x > 0.0:
		draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), cor_cheia.lightened(0.45))


func _parte(fracao: float, w: float, h: float) -> Rect2:
	var largura := roundf(w * fracao)
	if lado_direito:
		return Rect2(w - largura, 0, largura, h)
	return Rect2(0, 0, largura, h)
