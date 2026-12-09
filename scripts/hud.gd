extends CanvasLayer
# HUD DO CANTO SUPERIOR: VIDA, POÇÕES, LATAS DE SALMÃO, CARGAS DO ESCUDO E
# BARRA DE CURA.
#
# CENA:
#   HUD (CanvasLayer)
#   ├── Contador (Control)
#   │   ├── IconePocao (TextureRect)
#   │   ├── Quantidade (Label)
#   │   └── Tecla (Control, scripts/tecla_mini.gd)   <- E, a tecla da cura
#   ├── ContadorSalmao (Control)       <- só aparece depois do acampamento
#   │   ├── Icone (TextureRect)
#   │   ├── Quantidade (Label)
#   │   └── Tecla (Control)            <- a tecla da ação, lida do Mapa de Entrada
#   ├── ContadorEscudo (Control)       <- mesma estrutura, mas o Icone é um
#   │                                     Control (scripts/icone_recarga.gd)
#   │                                     que mostra a recarga do amuleto
#   ├── BarraCura (ProgressBar)
#   ├── BarraVida (Control, scripts/barra_vida.gd)
#   └── Pausa (entidades/pausa.tscn)   <- menu do ESC

@onready var quantidade: Label = $Contador/Quantidade
@onready var barra_cura: ProgressBar = $BarraCura
# get_node_or_null: UMA HUD SEM BARRA DE VIDA AINDA FUNCIONA, SÓ NÃO MOSTRA A VIDA.
@onready var barra_vida: Control = get_node_or_null("BarraVida")
@onready var contador_salmao: Control = get_node_or_null("ContadorSalmao")
@onready var contador_escudo: Control = get_node_or_null("ContadorEscudo")

## QUANTO TEMPO O CONTADOR FICA DESTACADO DEPOIS DE MUDAR.
const TEMPO_DESTAQUE = 0.4
const COR_DESTAQUE = Color(1.0, 0.69, 0.24)   # ÂMBAR: GANHOU OU GASTOU
const COR_NEGADA = Color(1.0, 0.35, 0.3)      # VERMELHO: A TECLA NÃO FEZ NADA
const COR_NORMAL = Color.WHITE

# Label -> SEGUNDOS QUE FALTAM DE DESTAQUE. UM RELÓGIO POR CONTADOR: COM UM SÓ,
# PEGAR UMA POÇÃO APAGAVA O DESTAQUE DO SALMÃO NO MEIO.
var _destaques: Dictionary = {}
var _jogador: Node = null


func _ready() -> void:
	Estado.pocoes_mudaram.connect(_atualizar_pocoes)
	Estado.latas_mudaram.connect(_atualizar_latas)
	Estado.escudos_mudaram.connect(_atualizar_escudos)
	Estado.presente_recebido.connect(_atualizar_habilidades)
	# DESENHA OS VALORES INICIAIS SEM DESTAQUE: OS SINAIS SÓ DISPARAM EM
	# MUDANÇAS, ENTÃO SEM ISSO A HUD NASCERIA EM BRANCO ATÉ A PRIMEIRA POÇÃO.
	quantidade.text = "x%d" % Estado.pocoes
	_escrever(contador_salmao, Estado.latas, "comer_salmao")
	_escrever(contador_escudo, Estado.escudos, "escudo")
	_atualizar_habilidades()

	barra_cura.min_value = 0
	barra_cura.max_value = 100
	barra_cura.value = 0
	# NASCE ESCONDIDA. SÓ APARECE ENQUANTO O JOGADOR SEGURA O E.
	barra_cura.visible = false

	_ligar_no_jogador()


# PROCURA O GRIMALKIN PELO GRUPO EM VEZ DE DEPENDER DE UMA REFERÊNCIA
# ARRASTADA NO INSPETOR -- QUE SE PERDE TODA VEZ QUE A CENA É MEXIDA.
func _ligar_no_jogador() -> void:
	var jogadores := get_tree().get_nodes_in_group("Player")
	if jogadores.is_empty():
		push_error("HUD: jogador não encontrado no grupo Player")
		return
	var p = jogadores[0]
	_jogador = p
	if p.has_signal("progresso_cura"):
		p.progresso_cura.connect(_atualizar_cura)
	if p.has_signal("vida_mudou"):
		p.vida_mudou.connect(_atualizar_vida)
	if p.has_signal("acao_negada"):
		p.acao_negada.connect(_acao_negada)

	# O Player EMITE vida_mudou NO _ready DELE, QUE RODA ANTES DESTE PORQUE
	# ELE VEM ANTES DA HUD NA ÁRVORE. QUANDO A HUD SE LIGA, ESSE PRIMEIRO
	# SINAL JÁ PASSOU, ENTÃO O VALOR INICIAL É LIDO DIRETO DO JOGADOR.
	if barra_vida and "vida" in p:
		barra_vida.definir(p.vida, p.VIDA_MAXIMA, false)


func _process(delta: float) -> void:
	for rotulo in _destaques.keys():
		_destaques[rotulo] -= delta
		if _destaques[rotulo] <= 0.0:
			rotulo.modulate = COR_NORMAL
			_destaques.erase(rotulo)

	# O ÍCONE DO ESCUDO FICA ACESO ENQUANTO A BOLHA EXISTE E, DEPOIS DELA,
	# TRANSLÚCIDO, ENCHENDO DE BAIXO PRA CIMA ATÉ O AMULETO RECARREGAR. É O QUE
	# DIZ AO JOGADOR QUANDO O K VAI FUNCIONAR DE NOVO.
	if contador_escudo and _jogador and is_instance_valid(_jogador) and _jogador.has_method("carga_do_amuleto"):
		var icone := contador_escudo.get_node("Icone")
		if "cheio" in icone:
			icone.aceso = _jogador.protegido()
			icone.cheio = _jogador.carga_do_amuleto()


# ──────────────────────────────────────────────── contadores

func _atualizar_pocoes(valor: int) -> void:
	quantidade.text = "x%d" % valor
	# PISCA EM ÂMBAR POR UM INSTANTE. SEM ISSO O JOGADOR PEGA UM BAÚ E
	# NÃO PERCEBE QUE GANHOU ALGO -- O NÚMERO MUDA NUM CANTO QUE ELE
	# NÃO ESTÁ OLHANDO.
	_destacar(quantidade, COR_DESTAQUE)


func _atualizar_latas(valor: int) -> void:
	_escrever(contador_salmao, valor, "comer_salmao")
	_destacar(_rotulo(contador_salmao), COR_DESTAQUE)
	_atualizar_habilidades()


func _atualizar_escudos(valor: int) -> void:
	_escrever(contador_escudo, valor, "escudo")
	_destacar(_rotulo(contador_escudo), COR_DESTAQUE)


# OS DOIS CONTADORES NOVOS SÓ APARECEM DEPOIS QUE O GATO DO ACAMPAMENTO EXPLICA
# AS TECLAS. ANTES DISSO SERIAM DOIS ÍCONES SEM SENTIDO NA FLORESTA.
# A LATA TAMBÉM APARECE SE O JOGADOR JÁ TIVER ALGUMA (TESTANDO A FLORESTA 2
# DIRETO PELO EDITOR, POR EXEMPLO).
func _atualizar_habilidades() -> void:
	if contador_salmao:
		contador_salmao.visible = Estado.recebeu_presente or Estado.latas > 0
	if contador_escudo:
		contador_escudo.visible = Estado.recebeu_presente or Estado.escudos > 0


func _acao_negada(qual: String) -> void:
	var alvo := contador_salmao if qual == "salmao" else contador_escudo
	if alvo == null or not alvo.visible:
		return
	_destacar(_rotulo(alvo), COR_NEGADA)


func _escrever(contador: Control, valor: int, acao: String) -> void:
	if contador == null:
		return
	_rotulo(contador).text = "x%d" % valor
	# A TECLINHA LÊ A TECLA DA AÇÃO SOZINHA (scripts/tecla_mini.gd). AQUI SÓ
	# PEDE PRA REDESENHAR, CASO O MAPA DE ENTRADA TENHA MUDADO.
	var tecla: CanvasItem = contador.get_node_or_null("Tecla")
	if tecla:
		tecla.queue_redraw()


func _rotulo(contador: Control) -> Label:
	if contador == null:
		return null
	return contador.get_node("Quantidade")


func _destacar(rotulo: Label, cor: Color) -> void:
	if rotulo == null:
		return
	rotulo.modulate = cor
	_destaques[rotulo] = TEMPO_DESTAQUE


# ──────────────────────────────────────────────── vida e cura

func _atualizar_vida(atual: int, maximo: int) -> void:
	if barra_vida:
		barra_vida.definir(atual, maximo)


func _atualizar_cura(valor: float) -> void:
	barra_cura.value = valor * 100.0
	# SÓ APARECE ENQUANTO ESTÁ CURANDO. UMA BARRA VAZIA PERMANENTE NA TELA
	# VIRA RUÍDO E O JOGADOR PARA DE ENXERGAR ELA.
	barra_cura.visible = valor > 0.0
