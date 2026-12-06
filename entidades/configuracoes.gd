class_name Configuracoes
extends RefCounted
# CONFIGURAÇÕES DO JOGADOR: VOLUME E JANELA.
#
# TUDO AQUI É static: QUALQUER SCRIPT USA Configuracoes.volume_musica OU
# Configuracoes.aplicar() SEM PRECISAR REGISTRAR UM AUTOLOAD NOVO. O class_name
# NO TOPO É O QUE TORNA O NOME CONHECIDO NO PROJETO INTEIRO.
#
# OS VALORES FICAM EM user://configuracoes.cfg. NO WINDOWS ISSO É
# %APPDATA%\Godot\app_userdata\a-lenda-de-grimalkin; NO UBUNTU,
# ~/.local/share/godot/app_userdata/a-lenda-de-grimalkin.

const ARQUIVO := "user://configuracoes.cfg"
## RESOLUÇÃO INTERNA DO JOGO. A JANELA É SEMPRE UM MÚLTIPLO INTEIRO DELA,
## COMO O GDD PEDE, PRA CADA PIXEL DO JOGO VIRAR UM QUADRADO DO MESMO TAMANHO.
const BASE := Vector2i(288, 208)
const ESCALAS: Array[int] = [2, 3, 4, 5, 6]

const PADRAO_MUSICA := 0.8
const PADRAO_EFEITOS := 0.8
const PADRAO_ESCALA := 3

## VOLUMES DE 0.0 A 1.0. O 0 SILENCIA O BUS POR COMPLETO.
static var volume_musica: float = PADRAO_MUSICA
static var volume_efeitos: float = PADRAO_EFEITOS
## MULTIPLICADOR DA JANELA: 3 = 864 x 624.
static var escala: int = PADRAO_ESCALA
static var tela_cheia: bool = false

static var _iniciado: bool = false


## CARREGA E APLICA UMA VEZ SÓ POR SESSÃO. O MENU INICIAL CHAMA ISTO TODA VEZ
## QUE APARECE, MAS SÓ A PRIMEIRA CONTA: APLICAR DE NOVO RECENTRALIZARIA UMA
## JANELA QUE O JOGADOR ARRASTOU PRA OUTRO LUGAR.
static func iniciar() -> void:
	if _iniciado:
		return
	_iniciado = true
	carregar()
	aplicar()


static func carregar() -> void:
	var cfg := ConfigFile.new()
	# ARQUIVO AUSENTE NA PRIMEIRA VEZ QUE O JOGO ABRE: FICAM OS PADRÕES.
	if cfg.load(ARQUIVO) != OK:
		return
	volume_musica = clampf(cfg.get_value("audio", "musica", PADRAO_MUSICA), 0.0, 1.0)
	volume_efeitos = clampf(cfg.get_value("audio", "efeitos", PADRAO_EFEITOS), 0.0, 1.0)
	escala = int(cfg.get_value("video", "escala", PADRAO_ESCALA))
	tela_cheia = bool(cfg.get_value("video", "tela_cheia", false))


static func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "musica", volume_musica)
	cfg.set_value("audio", "efeitos", volume_efeitos)
	cfg.set_value("video", "escala", escala)
	cfg.set_value("video", "tela_cheia", tela_cheia)
	var erro := cfg.save(ARQUIVO)
	if erro != OK:
		push_error("Configuracoes: não foi possível salvar (%s)." % error_string(erro))


static func restaurar_padrao() -> void:
	volume_musica = PADRAO_MUSICA
	volume_efeitos = PADRAO_EFEITOS
	escala = PADRAO_ESCALA
	tela_cheia = false


static func aplicar() -> void:
	aplicar_audio()
	aplicar_janela()


static func aplicar_audio() -> void:
	_volume_do_bus("Musica", volume_musica)
	_volume_do_bus("Efeitos", volume_efeitos)


static func aplicar_janela() -> void:
	var arvore := Engine.get_main_loop() as SceneTree
	# AMPLIAÇÃO SÓ POR NÚMERO INTEIRO. EM TELA CHEIA, O QUE SOBRA DA DIVISÃO
	# VIRA BORDA EM VEZ DE PIXELS DE TAMANHOS DIFERENTES.
	arvore.root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER

	if tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var opcoes := escalas_disponiveis()
	# UMA ESCALA SALVA NUM MONITOR MAIOR PODE NÃO CABER NESTE.
	if not opcoes.has(escala):
		escala = opcoes[opcoes.size() - 1] if escala > opcoes[opcoes.size() - 1] else opcoes[0]
	var tamanho := BASE * escala
	DisplayServer.window_set_size(tamanho)
	var area := DisplayServer.screen_get_usable_rect()
	DisplayServer.window_set_position(area.position + (area.size - tamanho) / 2)


## ESCALAS CUJA JANELA CABE NA ÁREA ÚTIL DA TELA (SEM A BARRA DE TAREFAS).
static func escalas_disponiveis() -> Array[int]:
	var area := DisplayServer.screen_get_usable_rect().size
	var lista: Array[int] = []
	for e in ESCALAS:
		if BASE.x * e <= area.x and BASE.y * e <= area.y:
			lista.append(e)
	# MONITOR MENOR QUE 576 x 416, OU SEM MONITOR (MODO --headless).
	if lista.is_empty():
		lista.append(1)
	return lista


static func texto_da_escala(e: int) -> String:
	return "%d×%d" % [BASE.x * e, BASE.y * e]


static func _volume_do_bus(nome: String, volume: float) -> void:
	var i := AudioServer.get_bus_index(nome)
	if i == -1:
		# SEM O default_bus_layout.tres NA RAIZ DO PROJETO, O BUS NÃO EXISTE.
		push_warning("Configuracoes: bus de áudio \"%s\" não existe." % nome)
		return
	AudioServer.set_bus_mute(i, volume <= 0.0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume, 0.0001)))
