extends CanvasLayer

## EMITIDO QUANDO A CONVERSA INTEIRA ACABA.
signal dialogo_terminou

## CARACTERES POR SEGUNDO. 30 É CONFORTÁVEL; ACIMA DE 50 O JOGADOR
## NÃO PERCEBE MAIS O EFEITO E PODERIA SER TEXTO INSTANTÂNEO.
@export var velocidade_texto: float = 30.0

## NARRAÇÃO CORRE MAIS DEVAGAR DE PROPÓSITO: ELA É UMA PAUSA, NÃO FALA.
@export var velocidade_narracao: float = 22.0

## GRUPO DO JOGADOR, PRA CONGELAR ELE DURANTE A CONVERSA.
@export var grupo_do_jogador: String = "Player"

var _linhas: Array = []
var _indice: int = 0
var _ativo: bool = false
var _escrevendo: bool = false
var _tempo: float = 0.0
var _velocidade_atual: float = 30.0

# GUARDA O FRAME EM QUE A CONVERSA ABRIU. A AMIGA E A CAIXA LEEM A MESMA
# TECLA, ENTÃO O E QUE ABRE A CONVERSA CHEGARIA AQUI NO MESMO FRAME E JÁ
# COMPLETARIA A PRIMEIRA FALA. COMPARAR O FRAME É MAIS CONFIÁVEL QUE UM
# BOOLEANO, QUE DEPENDE DA ORDEM EM QUE OS NÓS SÃO PROCESSADOS.
var _frame_de_abertura: int = -1
# MESMA IDEIA NO FECHAMENTO: O E QUE FECHA A ÚLTIMA FALA NÃO PODE SER LIDO,
# NO MESMO QUADRO, POR QUEM ABRE CONVERSA (A ÍRIS, OS GATOS DA FOGUEIRA),
# SENÃO A CONVERSA FECHA E REABRE NA HORA.
var _frame_de_fechamento: int = -1

@onready var painel: Control = $Painel
@onready var retrato: TextureRect = $Painel/Retrato
@onready var rotulo_nome: Label = $Painel/Nome
@onready var texto: RichTextLabel = $Painel/Texto
@onready var seta: Label = $Painel/Seta


func _ready() -> void:
	painel.visible = false
	seta.visible = false
	# NECESSÁRIO PRA NARRAÇÃO SAIR EM ITÁLICO. SEM ISSO AS TAGS [i]
	# APARECERIAM COMO TEXTO LITERAL NA TELA.
	texto.bbcode_enabled = true


## true QUANDO NÃO HÁ CONVERSA ABERTA E NENHUMA ACABOU DE FECHAR NESTE QUADRO.
## QUEM ABRE CONVERSA DEVE CHECAR ISTO ANTES DE CHAMAR iniciar().
func esta_livre() -> bool:
	return not _ativo and Engine.get_process_frames() != _frame_de_fechamento


## CHAMADO DE FORA PRA COMEÇAR UMA CONVERSA.
## CADA ITEM DE `linhas` É UM DICIONÁRIO:
##   FALA:     { "nome": "Íris", "texto": "...", "retrato": <Texture2D> }
##   NARRAÇÃO: { "narracao": true, "texto": "...", "retrato": <Texture2D> }
func iniciar(linhas: Array) -> void:
	if linhas.is_empty() or _ativo:
		return
	_linhas = linhas
	_indice = 0
	_ativo = true
	_frame_de_abertura = Engine.get_process_frames()
	painel.visible = true
	_congelar_jogador(true)
	_mostrar_linha()


func _process(delta: float) -> void:
	if not _ativo:
		return

	# IGNORA O MESMO APERTO DE E QUE ABRIU A CONVERSA.
	if Engine.get_process_frames() == _frame_de_abertura:
		return

	if _escrevendo:
		_tempo += delta
		# visible_ratio VAI DE 0 A 1. DIVIDO PELO TOTAL DE CARACTERES PRA
		# A VELOCIDADE SER CONSTANTE INDEPENDENTE DO TAMANHO DA FRASE.
		var total := float(max(texto.get_total_character_count(), 1))
		texto.visible_ratio = min((_tempo * _velocidade_atual) / total, 1.0)
		if texto.visible_ratio >= 1.0:
			_terminar_escrita()

	if Input.is_action_just_pressed("interagir"):
		if _escrevendo:
			# PRIMEIRO TOQUE: COMPLETA A FRASE NA HORA.
			# SEM ISSO QUEM LÊ RÁPIDO FICA ESPERANDO A ANIMAÇÃO.
			_terminar_escrita()
		else:
			_avancar()


func _mostrar_linha() -> void:
	var linha: Dictionary = _linhas[_indice]
	var eh_narracao: bool = linha.get("narracao", false)

	# NARRAÇÃO NÃO TEM NOME: É ISSO QUE A SEPARA VISUALMENTE DA FALA.
	rotulo_nome.text = "" if eh_narracao else linha.get("nome", "")

	# MANTÉM O RETRATO ANTERIOR SE A LINHA NÃO TROUXER UM.
	var img = linha.get("retrato", null)
	if img != null:
		retrato.texture = img
	retrato.visible = retrato.texture != null

	var corpo: String = linha.get("texto", "")
	if eh_narracao:
		# ITÁLICO E CINZA CLARO. O JOGADOR LÊ COMO RUBRICA, NÃO COMO VOZ.
		texto.text = "[i][color=#b9b3c7]%s[/color][/i]" % corpo
		_velocidade_atual = velocidade_narracao
	else:
		texto.text = corpo
		_velocidade_atual = velocidade_texto

	texto.visible_ratio = 0.0
	_tempo = 0.0
	_escrevendo = true
	seta.visible = false


func _terminar_escrita() -> void:
	texto.visible_ratio = 1.0
	_escrevendo = false
	seta.visible = true


func _avancar() -> void:
	_indice += 1
	if _indice >= _linhas.size():
		_encerrar()
	else:
		_mostrar_linha()


func _encerrar() -> void:
	_ativo = false
	_frame_de_fechamento = Engine.get_process_frames()
	painel.visible = false
	seta.visible = false
	_congelar_jogador(false)
	dialogo_terminou.emit()


# CONGELA O JOGADOR PRA ELE NÃO SAIR ANDANDO NO MEIO DA CONVERSA.
# ZERO A VELOCIDADE TAMBÉM: SEM ISSO ELE VOLTA DESLIZANDO QUANDO
# O CONTROLE É DEVOLVIDO.
func _congelar_jogador(congelar: bool) -> void:
	var nodes := get_tree().get_nodes_in_group(grupo_do_jogador)
	if nodes.is_empty():
		return
	var p = nodes[0]
	# O Player.gd SABE SE CONGELAR SOZINHO: PARA A FÍSICA, ZERA A VELOCIDADE,
	# VOLTA PRA ANIMAÇÃO idle E DESLIGA O GOLPE. SÓ PARAR A FÍSICA DAQUI DE
	# FORA DEIXAVA O GRIMALKIN ANDANDO NO LUGAR DURANTE A CONVERSA.
	if p.has_method("congelar"):
		p.congelar(congelar)
		return
	# PLANO B PRA QUALQUER OUTRO NÓ NO GRUPO DO JOGADOR.
	if congelar and "velocity" in p:
		p.velocity = Vector2.ZERO
	p.set_physics_process(not congelar)
