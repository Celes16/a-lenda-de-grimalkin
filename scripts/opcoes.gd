extends Control
# PAINEL DE OPÇÕES: ÁUDIO, VÍDEO E CONTROLES, COMO NOS WIREFRAMES DO GDD.
#
# É UMA CENA PRÓPRIA (entidades/opcoes.tscn) E NÃO PARTE DO MENU INICIAL:
# A TELA DE PAUSA DO GDD TAMBÉM TEM UM BOTÃO "OPÇÕES", E VAI REUSAR ESTA
# MESMA CENA EM VEZ DE TER UMA CÓPIA.
#
# AS MUDANÇAS VALEM NA HORA, PRA O JOGADOR OUVIR O VOLUME E VER A JANELA
# ENQUANTO AJUSTA. "SALVAR" GRAVA NO ARQUIVO; "VOLTAR" DESFAZ O QUE NÃO FOI
# SALVO; "PADRÃO" VOLTA AOS VALORES DE FÁBRICA (E AINDA PRECISA DE SALVAR).

## EMITIDO AO FECHAR, POR "VOLTAR", "SALVAR" OU ESC. QUEM ABRIU DEVOLVE O FOCO.
signal fechado

# AÇÕES MOSTRADAS NA ABA CONTROLES, NA ORDEM. AS TECLAS SÃO LIDAS DO
# InputMap, ENTÃO A TELA ACOMPANHA QUALQUER MUDANÇA NO MAPA DE ENTRADA.
const ACOES := [
	["left", "Esquerda"],
	["right", "Direita"],
	["jump", "Pular"],
	["attack", "Atacar"],
	["interagir", "Interagir/curar"],
	["comer_salmao", "Comer salmão"],
	["escudo", "Escudo"],
	["ui_cancel", "Pausa"],
]
# A FONTE m5x7 NÃO TEM SETAS (←→), ENTÃO AS TECLAS ESPECIAIS VIRAM PALAVRAS.
const NOMES_TECLAS := {
	"Left": "Seta esq.", "Right": "Seta dir.", "Up": "Seta cima", "Down": "Seta baixo",
	"Space": "Espaço", "Escape": "Esc", "Enter": "Enter", "Shift": "Shift", "Ctrl": "Ctrl",
}

@onready var aba_audio: Button = %AbaAudio
@onready var aba_video: Button = %AbaVideo
@onready var aba_controles: Button = %AbaControles
@onready var conteudo_audio: Control = %Audio
@onready var conteudo_video: Control = %Video
@onready var conteudo_controles: GridContainer = %Controles
@onready var slider_musica: HSlider = %SliderMusica
@onready var slider_efeitos: HSlider = %SliderEfeitos
@onready var porcento_musica: Label = %PorcentoMusica
@onready var porcento_efeitos: Label = %PorcentoEfeitos
@onready var botao_resolucao: Button = %BotaoResolucao
@onready var botao_exibicao: Button = %BotaoExibicao
@onready var botao_padrao: Button = %Padrao
@onready var botao_voltar: Button = %Voltar
@onready var botao_salvar: Button = %Salvar

# VALORES DE QUANDO O PAINEL ABRIU. É O QUE O "VOLTAR" RESTAURA.
var _antes: Dictionary = {}
# EVITA QUE ATUALIZAR OS SLIDERS PELO CÓDIGO DISPARE value_changed E
# APLIQUE O VOLUME DE NOVO NO MEIO DA ATUALIZAÇÃO.
var _atualizando: bool = false


func _ready() -> void:
	visible = false

	# UM ButtonGroup FAZ AS TRÊS ABAS FUNCIONAREM COMO RÁDIO: SÓ UMA FICA
	# MARCADA. É O QUE MANTÉM O SUBLINHADO SÓ NA ABA ATUAL.
	var grupo := ButtonGroup.new()
	for aba in [aba_audio, aba_video, aba_controles]:
		aba.toggle_mode = true
		aba.button_group = grupo
	aba_audio.pressed.connect(_mostrar_aba.bind(conteudo_audio))
	aba_video.pressed.connect(_mostrar_aba.bind(conteudo_video))
	aba_controles.pressed.connect(_mostrar_aba.bind(conteudo_controles))

	slider_musica.value_changed.connect(_ao_mudar_musica)
	slider_efeitos.value_changed.connect(_ao_mudar_efeitos)
	botao_resolucao.pressed.connect(_proxima_resolucao)
	botao_exibicao.pressed.connect(_alternar_exibicao)
	botao_padrao.pressed.connect(_padrao)
	botao_voltar.pressed.connect(_voltar)
	botao_salvar.pressed.connect(_salvar)

	_montar_controles()


## CHAMADO POR QUEM ABRE O PAINEL (MENU INICIAL, E DEPOIS A PAUSA).
func abrir() -> void:
	_antes = {
		"musica": Configuracoes.volume_musica,
		"efeitos": Configuracoes.volume_efeitos,
		"escala": Configuracoes.escala,
		"tela_cheia": Configuracoes.tela_cheia,
	}
	_atualizar_campos()
	visible = true
	aba_audio.button_pressed = true
	_mostrar_aba(conteudo_audio)
	# FOCO NA ABA: SEM ELE, TECLADO E CONTROLE NÃO CONSEGUEM ENTRAR NO PAINEL.
	aba_audio.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_voltar()


# ──────────────────────────────────────────────── abas

func _mostrar_aba(qual: Control) -> void:
	for c in [conteudo_audio, conteudo_video, conteudo_controles]:
		c.visible = c == qual


# ──────────────────────────────────────────────── áudio

func _ao_mudar_musica(valor: float) -> void:
	porcento_musica.text = "%d%%" % int(valor)
	if _atualizando:
		return
	Configuracoes.volume_musica = valor / 100.0
	Configuracoes.aplicar_audio()


func _ao_mudar_efeitos(valor: float) -> void:
	porcento_efeitos.text = "%d%%" % int(valor)
	if _atualizando:
		return
	Configuracoes.volume_efeitos = valor / 100.0
	Configuracoes.aplicar_audio()


# ──────────────────────────────────────────────── vídeo

# UM BOTÃO QUE AVANÇA PELAS RESOLUÇÕES EM VEZ DE UMA LISTA SUSPENSA: A LISTA
# DO GODOT ABRE UMA JANELA PRÓPRIA, FORA DO TEMA E DA ESCALA DO JOGO.
func _proxima_resolucao() -> void:
	var opcoes := Configuracoes.escalas_disponiveis()
	var i := opcoes.find(Configuracoes.escala)
	Configuracoes.escala = opcoes[(i + 1) % opcoes.size()]
	Configuracoes.aplicar_janela()
	_atualizar_campos()


func _alternar_exibicao() -> void:
	Configuracoes.tela_cheia = not Configuracoes.tela_cheia
	Configuracoes.aplicar_janela()
	_atualizar_campos()


# ──────────────────────────────────────────────── rodapé

func _padrao() -> void:
	Configuracoes.restaurar_padrao()
	Configuracoes.aplicar()
	_atualizar_campos()


func _voltar() -> void:
	Configuracoes.volume_musica = _antes.get("musica", Configuracoes.volume_musica)
	Configuracoes.volume_efeitos = _antes.get("efeitos", Configuracoes.volume_efeitos)
	var mudou_janela: bool = (_antes.get("escala") != Configuracoes.escala
		or _antes.get("tela_cheia") != Configuracoes.tela_cheia)
	Configuracoes.escala = _antes.get("escala", Configuracoes.escala)
	Configuracoes.tela_cheia = _antes.get("tela_cheia", Configuracoes.tela_cheia)
	Configuracoes.aplicar_audio()
	# SÓ MEXE NA JANELA SE ELA MUDOU: aplicar_janela() TAMBÉM RECENTRALIZA,
	# E ISSO MOVERIA UMA JANELA QUE O JOGADOR ARRASTOU DE LUGAR.
	if mudou_janela:
		Configuracoes.aplicar_janela()
	_fechar()


func _salvar() -> void:
	Configuracoes.salvar()
	_fechar()


func _fechar() -> void:
	visible = false
	fechado.emit()


# ──────────────────────────────────────────────── auxiliares

func _atualizar_campos() -> void:
	_atualizando = true
	slider_musica.value = roundf(Configuracoes.volume_musica * 100.0)
	slider_efeitos.value = roundf(Configuracoes.volume_efeitos * 100.0)
	_atualizando = false
	porcento_musica.text = "%d%%" % int(slider_musica.value)
	porcento_efeitos.text = "%d%%" % int(slider_efeitos.value)

	botao_resolucao.text = Configuracoes.texto_da_escala(Configuracoes.escala)
	botao_exibicao.text = "Tela cheia" if Configuracoes.tela_cheia else "Janela"
	# EM TELA CHEIA O TAMANHO VEM DO MONITOR; TROCAR A RESOLUÇÃO NÃO FARIA NADA.
	botao_resolucao.disabled = Configuracoes.tela_cheia


func _montar_controles() -> void:
	for filho in conteudo_controles.get_children():
		filho.queue_free()
	for par in ACOES:
		var acao: String = par[0]
		var nome := Label.new()
		nome.text = par[1]
		var teclas := Label.new()
		teclas.text = _teclas_da_acao(acao)
		# COR DA FONTE E NÃO modulate: O modulate TINGIRIA O CONTORNO PRETO JUNTO.
		teclas.add_theme_color_override("font_color", Color(1, 0.69, 0.24))
		conteudo_controles.add_child(nome)
		conteudo_controles.add_child(teclas)


func _teclas_da_acao(acao: String) -> String:
	if not InputMap.has_action(acao):
		return "-"
	var nomes: Array[String] = []
	for ev in InputMap.action_get_events(acao):
		if ev is InputEventKey:
			var codigo: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			var texto := OS.get_keycode_string(codigo)
			nomes.append(NOMES_TECLAS.get(texto, texto))
	return " / ".join(nomes) if not nomes.is_empty() else "-"
