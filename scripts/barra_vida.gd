extends Control
# BARRA DE VIDA EM SEGMENTOS, NO ESTILO DA FIGURA DO GDD: UM QUADRADO POR
# PONTO DE VIDA, VERDE COM A VIDA CHEIA, ÂMBAR NO MEIO E VERMELHO NO FIM.
#
# DESENHADA EM CÓDIGO (_draw) EM VEZ DE UM NÓ POR SEGMENTO: SE A VIDA
# MÁXIMA MUDAR, A BARRA SE AJUSTA SOZINHA, SEM ADICIONAR NADA NA CENA.

## LARGURA E ALTURA DE CADA SEGMENTO, EM PIXELS DO JOGO.
@export var tamanho_segmento: Vector2i = Vector2i(9, 6)
## ESPAÇO ENTRE UM SEGMENTO E OUTRO.
@export var espaco: int = 2

@export_group("Cores")
@export var cor_cheia: Color = Color(0.42, 0.66, 0.30)
@export var cor_media: Color = Color(0.85, 0.58, 0.22)
@export var cor_baixa: Color = Color(0.80, 0.16, 0.16)
@export var cor_vazia: Color = Color(0.16, 0.13, 0.20)
@export var cor_contorno: Color = Color(0.13, 0.09, 0.14)

## QUANTO TEMPO O SEGMENTO PERDIDO FICA BRANCO, EM SEGUNDOS. SEM ESSE
## CLARÃO O JOGADOR PERDE A CONTA NO MEIO DA AÇÃO: O SEGMENTO SIMPLESMENTE
## SOME NUM CANTO DA TELA QUE ELE NÃO ESTÁ OLHANDO.
const TEMPO_CLARAO = 0.35

var _atual: int = 0
var _maximo: int = 0
# UM VALOR POR SEGMENTO, DE 1 (BRANCO) A 0 (COR NORMAL).
var _clarao: Array[float] = []


func _ready() -> void:
	set_process(false)


## atual E maximo VÊM DO SINAL vida_mudou DO JOGADOR.
## piscar = false NA PRIMEIRA LEITURA, PRA BARRA NÃO NASCER PISCANDO.
func definir(atual: int, maximo: int, piscar: bool = true) -> void:
	if maximo != _maximo:
		_maximo = maximo
		_clarao.resize(maximo)
		_clarao.fill(0.0)
		custom_minimum_size = Vector2(
			maximo * tamanho_segmento.x + (maximo - 1) * espaco,
			tamanho_segmento.y)
		size = custom_minimum_size

	atual = clampi(atual, 0, maximo)
	if piscar and atual < _atual:
		for i in range(atual, mini(_atual, maximo)):
			_clarao[i] = 1.0
		set_process(true)
	_atual = atual
	queue_redraw()


func _process(delta: float) -> void:
	var algum := false
	for i in _clarao.size():
		if _clarao[i] > 0.0:
			_clarao[i] = maxf(_clarao[i] - delta / TEMPO_CLARAO, 0.0)
			algum = true
	queue_redraw()
	# DESLIGA O _process QUANDO NÃO HÁ CLARÃO: NÃO HÁ MOTIVO PRA REDESENHAR
	# A BARRA TODO QUADRO COM ELA PARADA.
	if not algum:
		set_process(false)


func _draw() -> void:
	if _maximo <= 0:
		return
	var cor_preenchida := _cor_da_vida()
	for i in _maximo:
		var x := i * (tamanho_segmento.x + espaco)
		var r := Rect2(x, 0, tamanho_segmento.x, tamanho_segmento.y)
		draw_rect(r, cor_contorno)
		var dentro := r.grow(-1)
		var cor := cor_preenchida if i < _atual else cor_vazia
		if i < _clarao.size() and _clarao[i] > 0.0:
			cor = cor.lerp(Color.WHITE, _clarao[i])
		draw_rect(dentro, cor)
		# BRILHO DE 1 PX NO TOPO DO SEGMENTO CHEIO: DÁ VOLUME SEM PRECISAR DE ARTE.
		if i < _atual:
			draw_rect(Rect2(dentro.position, Vector2(dentro.size.x, 1)), cor.lightened(0.35))


# AS MESMAS FAIXAS DA FIGURA DO GDD: ACIMA DE 60% VERDE, ACIMA DE 30% ÂMBAR,
# O RESTO VERMELHO. COM 5 PONTOS: 5 E 4 VERDE, 3 E 2 ÂMBAR, 1 VERMELHO.
func _cor_da_vida() -> Color:
	var fracao := float(_atual) / float(_maximo)
	if fracao > 0.6:
		return cor_cheia
	if fracao > 0.3:
		return cor_media
	return cor_baixa
