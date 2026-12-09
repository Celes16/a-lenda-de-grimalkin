@tool
extends Control
# TECLA EM MINIATURA DA HUD: UMA TECLINHA DE 7 x 8 PX COM A LETRA DESENHADA EM
# PIXEL (3 x 5). A MENOR FONTE QUE FICA NÍTIDA É A m5x7 NO TAMANHO 16, E A LETRA
# DELA FICAVA MAIOR QUE OS PRÓPRIOS ÍCONES.
#
# A LETRA VEM DO MAPA DE ENTRADA (Estado.nome_da_tecla): SE A TECLA DA AÇÃO
# MUDAR NAS CONFIGURAÇÕES DO PROJETO, A HUD ACOMPANHA. NOMES COMPRIDOS
# ("Space", "Shift") MOSTRAM SÓ A PRIMEIRA LETRA.
#
# @tool SÓ PRA APARECER DESENHADA NO EDITOR. NO EDITOR NÃO HÁ Estado, ENTÃO
# ELA MOSTRA A LETRA DO CAMPO "Letra No Editor".

## AÇÃO DO MAPA DE ENTRADA CUJA TECLA APARECE AQUI.
@export var acao: String = "interagir":
	set(v):
		acao = v
		queue_redraw()
## LETRA MOSTRADA SÓ NO EDITOR.
@export var letra_no_editor: String = "E":
	set(v):
		letra_no_editor = v
		queue_redraw()

const COR_BORDA := Color(0.13, 0.09, 0.14)
const COR_FACE := Color(0.30, 0.22, 0.33)
const COR_SOMBRA := Color(0.20, 0.14, 0.23)
const COR_LETRA := Color(1.0, 0.69, 0.24)

# LETRAS 3 x 5: CADA LINHA É UM NÚMERO DE 3 BITS (4 = ESQUERDA, 1 = DIREITA).
const GLIFOS := {
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [3, 4, 4, 4, 3], "D": [6, 5, 5, 5, 6],
	"E": [7, 4, 6, 4, 7], "F": [7, 4, 6, 4, 4], "G": [3, 4, 5, 5, 3], "H": [5, 5, 7, 5, 5],
	"I": [7, 2, 2, 2, 7], "J": [1, 1, 1, 5, 2], "K": [5, 5, 6, 5, 5], "L": [4, 4, 4, 4, 7],
	"M": [5, 7, 7, 5, 5], "N": [6, 5, 5, 5, 5], "O": [2, 5, 5, 5, 2], "P": [6, 5, 6, 4, 4],
	"Q": [2, 5, 5, 6, 3], "R": [6, 5, 6, 5, 5], "S": [3, 4, 2, 1, 6], "T": [7, 2, 2, 2, 2],
	"U": [5, 5, 5, 5, 7], "V": [5, 5, 5, 5, 2], "W": [5, 5, 7, 7, 5], "X": [5, 5, 2, 5, 5],
	"Y": [5, 5, 2, 2, 2], "Z": [7, 1, 2, 4, 7],
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [6, 1, 2, 4, 7], "3": [6, 1, 2, 1, 6],
	"4": [5, 5, 7, 1, 1], "5": [7, 4, 6, 1, 6], "6": [3, 4, 7, 5, 7], "7": [7, 1, 2, 2, 2],
	"8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 6], "?": [6, 1, 2, 0, 2],
}


func _ready() -> void:
	custom_minimum_size = Vector2(7, 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _letra() -> String:
	var nome := letra_no_editor
	if not Engine.is_editor_hint():
		nome = Estado.nome_da_tecla(acao)
	nome = nome.strip_edges().to_upper()
	if nome.is_empty():
		return "?"
	var primeira := nome.substr(0, 1)
	return primeira if GLIFOS.has(primeira) else "?"


func _draw() -> void:
	# TECLINHA: CONTORNO, FACE E UMA LINHA DE SOMBRA EMBAIXO, QUE DÁ A ALTURA
	# DE TECLA DE TECLADO.
	draw_rect(Rect2(0, 0, 7, 8), COR_BORDA)
	draw_rect(Rect2(1, 1, 5, 5), COR_FACE)
	draw_rect(Rect2(1, 6, 5, 1), COR_SOMBRA)
	var g: Array = GLIFOS[_letra()]
	for linha in 5:
		for coluna in 3:
			if int(g[linha]) & (4 >> coluna):
				draw_rect(Rect2(2 + coluna, 1 + linha, 1, 1), COR_LETRA)
