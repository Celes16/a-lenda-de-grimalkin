extends Node

# AUTOLOAD DE MÚSICA.
# FICA FORA DA ÁRVORE DA CENA, ENTÃO A FAIXA NÃO É CORTADA QUANDO O PORTAL TROCA DE CENA.

# VOLUME EM DECIBÉIS. 0 É O VOLUME ORIGINAL DO ARQUIVO; NEGATIVO ABAIXA.
const VOLUME_PADRAO := -8.0

# DURAÇÃO DO FADE CRUZADO, EM SEGUNDOS.
const DURACAO_FADE := 1.5

# -60 dB É INAUDÍVEL NA PRÁTICA. USADO COMO ALVO DE SAÍDA NO FADE.
const SILENCIO := -60.0

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _ativo: AudioStreamPlayer
var _caminho_atual: String = ""
var _volume: float = VOLUME_PADRAO
var _tween: Tween


func _ready() -> void:
	# DOIS REPRODUTORES SÃO O QUE PERMITE O FADE CRUZADO:
	# COM UM SÓ, A FAIXA ANTIGA TERIA QUE PARAR ANTES DA NOVA COMEÇAR — CORTE SECO.
	_a = _criar_reprodutor("MusicaA")
	_b = _criar_reprodutor("MusicaB")
	_ativo = _a


func _criar_reprodutor(nome: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = nome
	p.volume_db = SILENCIO
	# SE EXISTIR UM BUS CHAMADO "Musica" NO PAINEL DE ÁUDIO, USA ELE.
	# ASSIM O VOLUME DA MÚSICA PODE SER AJUSTADO SEM AFETAR EFEITOS SONOROS.
	if AudioServer.get_bus_index("Musica") != -1:
		p.bus = "Musica"
	add_child(p)
	return p


func tocar(faixa: AudioStream) -> void:
	if faixa == null:
		# AVISO VISÍVEL EM VEZ DE FALHA SILENCIOSA:
		# CAMPO VAZIO NO INSPETOR SERIA, SEM ISSO, APENAS "A MÚSICA NÃO TOCOU".
		push_warning("Musica.tocar() recebeu uma faixa vazia — confira o campo Faixa no Inspetor.")
		return

	# JÁ ESTÁ TOCANDO ESSE ARQUIVO: NÃO FAZ NADA.
	# É ISSO QUE PERMITE QUE OS TRÊS TRECHOS DA FLORESTA USEM O MESMO MP3
	# SEM QUE A MÚSICA REINICIE A CADA TROCA DE CENA.
	if faixa.resource_path == _caminho_atual and _ativo != null and _ativo.playing:
		return

	# GARANTE A REPETIÇÃO TAMBÉM NO CÓDIGO, ALÉM DA ABA IMPORTAR.
	# REDUNDÂNCIA PROPOSITAL: ESQUECER O LOOP EM UM ARQUIVO SÓ É FÁCIL E PASSA DESPERCEBIDO.
	if "loop" in faixa:
		faixa.loop = true

	var entrando: AudioStreamPlayer = _b if _ativo == _a else _a
	var saindo: AudioStreamPlayer = _ativo

	entrando.stream = faixa
	entrando.volume_db = SILENCIO
	entrando.play()

	_ativo = entrando
	_caminho_atual = faixa.resource_path

	_fade(saindo, entrando)


func _fade(saindo: AudioStreamPlayer, entrando: AudioStreamPlayer) -> void:
	# UM TWEEN ANTERIOR AINDA CORRENDO DISPUTARIA O MESMO volume_db.
	# POR ISSO ELE É DESCARTADO ANTES DE CRIAR O NOVO.
	if _tween != null and _tween.is_valid():
		_tween.kill()

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(entrando, "volume_db", _volume, DURACAO_FADE)

	if saindo != null and saindo.playing:
		_tween.tween_property(saindo, "volume_db", SILENCIO, DURACAO_FADE)
		# O stop() SÓ DEPOIS DO FADE TERMINAR. PARAR ANTES TRARIA O CORTE SECO DE VOLTA.
		_tween.chain().tween_callback(saindo.stop)


func parar(com_fade: bool = true) -> void:
	_caminho_atual = ""
	if _tween != null and _tween.is_valid():
		_tween.kill()

	var tocando: Array[AudioStreamPlayer] = []
	for p in [_a, _b]:
		if p.playing:
			tocando.append(p)

	# NADA TOCANDO: SAI SEM CRIAR TWEEN VAZIO.
	if tocando.is_empty():
		return

	if not com_fade:
		_parar_tudo()
		return

	_tween = create_tween()
	_tween.set_parallel(true)
	for p in tocando:
		_tween.tween_property(p, "volume_db", SILENCIO, DURACAO_FADE)
	_tween.chain().tween_callback(_parar_tudo)


func _parar_tudo() -> void:
	_a.stop()
	_b.stop()


func definir_volume(db: float) -> void:
	# GUARDA O VALOR PARA QUE A PRÓXIMA FAIXA TAMBÉM ENTRE NESSE VOLUME.
	_volume = db
	if _ativo != null and _ativo.playing:
		_ativo.volume_db = db


func faixa_atual() -> String:
	return _caminho_atual
