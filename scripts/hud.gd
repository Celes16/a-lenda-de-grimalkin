extends CanvasLayer
# HUD DO CANTO SUPERIOR: VIDA, CONTADOR DE POÇÕES E BARRA DE CURA.
#
# CENA:
#   HUD (CanvasLayer)
#   ├── Contador (HBoxContainer)
#   │   ├── IconePocao (TextureRect)
#   │   └── Quantidade (Label)
#   ├── BarraCura (ProgressBar)
#   └── BarraVida (Control, scripts/barra_vida.gd)

@onready var quantidade: Label = $Contador/Quantidade
@onready var barra_cura: ProgressBar = $BarraCura
# get_node_or_null: UMA HUD SEM BARRA DE VIDA AINDA FUNCIONA, SÓ NÃO MOSTRA A VIDA.
@onready var barra_vida: Control = get_node_or_null("BarraVida")

## QUANTO TEMPO O CONTADOR FICA DESTACADO DEPOIS DE MUDAR.
const TEMPO_DESTAQUE = 0.4
const COR_DESTAQUE = Color(1.0, 0.69, 0.24)   # ÂMBAR
const COR_NORMAL = Color.WHITE

var _destaque: float = 0.0


func _ready() -> void:
	Estado.pocoes_mudaram.connect(_atualizar_pocoes)
	# DESENHA O VALOR INICIAL: O SINAL SÓ DISPARA EM MUDANÇAS, ENTÃO SEM
	# ISSO A HUD NASCERIA EM BRANCO ATÉ A PRIMEIRA POÇÃO.
	_atualizar_pocoes(Estado.pocoes)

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
	if p.has_signal("progresso_cura"):
		p.progresso_cura.connect(_atualizar_cura)
	if p.has_signal("vida_mudou"):
		p.vida_mudou.connect(_atualizar_vida)

	# O Player EMITE vida_mudou NO _ready DELE, QUE RODA ANTES DESTE PORQUE
	# ELE VEM ANTES DA HUD NA ÁRVORE. QUANDO A HUD SE LIGA, ESSE PRIMEIRO
	# SINAL JÁ PASSOU, ENTÃO O VALOR INICIAL É LIDO DIRETO DO JOGADOR.
	if barra_vida and "vida" in p:
		barra_vida.definir(p.vida, p.VIDA_MAXIMA, false)


func _process(delta: float) -> void:
	if _destaque <= 0.0:
		return
	_destaque -= delta
	if _destaque <= 0.0:
		quantidade.modulate = COR_NORMAL


func _atualizar_pocoes(valor: int) -> void:
	quantidade.text = "x%d" % valor
	# PISCA EM ÂMBAR POR UM INSTANTE. SEM ISSO O JOGADOR PEGA UM BAÚ E
	# NÃO PERCEBE QUE GANHOU ALGO -- O NÚMERO MUDA NUM CANTO QUE ELE
	# NÃO ESTÁ OLHANDO.
	quantidade.modulate = COR_DESTAQUE
	_destaque = TEMPO_DESTAQUE


func _atualizar_vida(atual: int, maximo: int) -> void:
	if barra_vida:
		barra_vida.definir(atual, maximo)


func _atualizar_cura(valor: float) -> void:
	barra_cura.value = valor * 100.0
	# SÓ APARECE ENQUANTO ESTÁ CURANDO. UMA BARRA VAZIA PERMANENTE NA TELA
	# VIRA RUÍDO E O JOGADOR PARA DE ENXERGAR ELA.
	barra_cura.visible = valor > 0.0
