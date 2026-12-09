extends CanvasLayer
# HUD DA LUTA COM O FERRUGEM: AS DUAS BARRAS COMPRIDAS NO ALTO, OS NOMES
# EMBAIXO DELAS E OS AVISOS GRANDES NO MEIO DA TELA ("LUTE!", "VEM CÁ!").
# QUEM LIGA E ATUALIZA É A CENA DA LUTA (arena_ferrugem.gd).
#
# CENA:
#   HudLuta (CanvasLayer)
#   ├── BarraJogador (Control, scripts/barra_luta.gd)
#   ├── NomeJogador (Label)
#   ├── BarraChefe (Control, scripts/barra_luta.gd, Lado Direito marcado)
#   ├── NomeChefe (Label)
#   ├── Centro (Label)
#   └── Anuncio (Label)

@onready var barra_jogador: Control = $BarraJogador
@onready var barra_chefe: Control = $BarraChefe
@onready var anuncio: Label = $Anuncio

var _tween: Tween


func _ready() -> void:
	anuncio.visible = false


func definir_jogador(atual: int, maximo: int) -> void:
	barra_jogador.valor = float(atual) / float(maxi(maximo, 1))


func definir_chefe(atual: int, maximo: int) -> void:
	barra_chefe.valor = float(atual) / float(maxi(maximo, 1))


## TEXTO GRANDE NO MEIO DA TELA QUE ENTRA CRESCENDO E SAI APAGANDO.
## duracao <= 0 DEIXA O TEXTO NA TELA ATÉ O PRÓXIMO ANÚNCIO.
func anunciar(texto: String, cor: Color = Color(1, 0.69, 0.24), duracao: float = 1.1) -> void:
	if _tween:
		_tween.kill()
	anuncio.text = texto
	anuncio.add_theme_color_override("font_color", cor)
	anuncio.visible = true
	anuncio.modulate.a = 1.0
	anuncio.pivot_offset = anuncio.size / 2.0
	anuncio.scale = Vector2(1.6, 1.6)
	_tween = create_tween()
	_tween.tween_property(anuncio, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if duracao > 0.0:
		_tween.tween_interval(duracao)
		_tween.tween_property(anuncio, "modulate:a", 0.0, 0.3)
		_tween.tween_callback(func(): anuncio.visible = false)


func apagar_anuncio() -> void:
	if _tween:
		_tween.kill()
	anuncio.visible = false
