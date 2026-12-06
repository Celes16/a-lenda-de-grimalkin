extends Node2D

signal conversa_pedida

@export var grupo_do_jogador: String = "Player"

## ARRASTE AQUI A INSTÂNCIA DA CaixaDialogo QUE ESTÁ NA CENA PRINCIPAL.
## SE FICAR VAZIO, O SCRIPT PROCURA PELO GRUPO "dialogo".
@export var caixa: CanvasLayer

@export_group("Retratos")
@export var retrato_iris: Texture2D
@export var retrato_grimalkin: Texture2D

var _falas: Array = []

var _ja_conversou: bool = false
var _pocoes_entregues: bool = false
var _jogador_perto: bool = false

@onready var area: Area2D = $AreaDialogo
@onready var indicador: Label = $Indicador


func _ready() -> void:
	indicador.visible = false
	area.body_entered.connect(_ao_entrar)
	area.body_exited.connect(_ao_sair)
	_montar_falas()

	# A CONVERSA E A ENTREGA DAS POÇÕES FICAM GUARDADAS NO Estado, NÃO SÓ NESTE
	# NÓ. QUANDO O GRIMALKIN CAI NO ABISMO DA ABERTURA, A CENA É RECARREGADA E
	# ESTE NÓ NASCE DE NOVO COM AS VARIÁVEIS ZERADAS: SEM ISSO, CADA QUEDA
	# SEGUIDA DE OUTRA CONVERSA DAVA MAIS DUAS POÇÕES.
	_ja_conversou = Estado.falou_com_iris
	_pocoes_entregues = Estado.falou_com_iris

	# PROCURA A CAIXA PELO GRUPO. ASSIM NÃO DEPENDE DE ALGUÉM LEMBRAR
	# DE ARRASTAR A REFERÊNCIA NO INSPETOR -- QUE SE PERDE TODA VEZ QUE
	# A CENA É REORGANIZADA.
	if caixa == null:
		var achadas := get_tree().get_nodes_in_group("dialogo")
		if achadas.size() > 0:
			caixa = achadas[0]

	if caixa:
		conversa_pedida.connect(_abrir_conversa)
		caixa.dialogo_terminou.connect(_ao_terminar)
	else:
		push_error("CaixaDialogo não encontrada")


# A ABERTURA EXISTE PRA ENTREGAR OS FRASCOS, A CULPA DO GRIMALKIN E UMA
# PROMESSA -- NÃO PRA EXPLICAR O MUNDO. NINGUÉM DESCREVE A QUÍMICA DO SORO:
# A ÍRIS DESCREVE O EFEITO, QUE É O QUE O JOGADOR PRECISA PRA JOGAR.
#
# AS LINHAS COM "narracao": true SÃO RUBRICAS -- ITÁLICO, SEM NOME, MAIS
# DEVAGAR. ELAS SUBSTITUEM A TROCA DE RETRATO POR OUTRA EXPRESSÃO.
func _montar_falas() -> void:
	_falas = [
		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Grimalkin. Tem certeza?"},

		{"narracao": true, "retrato": retrato_grimalkin,
		 "texto": "Ele demora a responder. Os olhos no chão."},

		{"nome": "Grimalkin", "retrato": retrato_grimalkin,
		 "texto": "Tenho."},

		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Vellumiar era próspero, mesmo depois da pandemia. Não sabíamos que o destino da vila se tornaria pior."},

		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "A tragédia do laboratório veio e Vermis deixou todos como seus escravos. Tudo culpa daqueles experimentos! A cidade poderia ter paz se não fosse por eles..."},

		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Embora não sejam mais os mesmos, ataquem os desconhecidos e não se lembrem do próprio nome, os gatos da vila não morreram."},

		{"narracao": true, "retrato": retrato_grimalkin,
		 "texto": "Grimalkin fecha a pata em volta do cinto. A capa pesa mais do que antes."},

		# A FALA MAIS IMPORTANTE DA ABERTURA: TRANSFORMA O RESTO DO JOGO
		# DE RESGATE EM REPARAÇÃO.
		{"nome": "Grimalkin", "retrato": retrato_grimalkin,
		 "texto": "Eu sei o que tem na água. Eu ajudei a escrever a fórmula."},

		# A REAÇÃO DELA DIZ MAIS QUE QUALQUER FALA: ELA JÁ SABIA, E MESMO
		# ASSIM CHAMOU ELE.
		{"narracao": true, "retrato": retrato_iris,
		 "texto": "Íris não parece surpresa."},

		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Então você sabe que isso pode dar muito errado."},

		{"nome": "Grimalkin", "retrato": retrato_grimalkin,
		 "texto": "Por isso tem que ser eu, eu preciso testar essa cura."},

		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Tome duas poções."},

		{"narracao": true, "retrato": retrato_iris,
		 "texto": "Ela põe os frascos na pata dele, um por um."},

		{"nome": "Grimalkin", "retrato": retrato_grimalkin,
		 "texto": "Obrigado, vai dar tudo certo, acredite em mim."},

		# EXPLICA POR QUE EXISTEM BAÚS NA FLORESTA E POR QUE AINDA ESTÃO LÁ.
		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Na noite em que o castelo caiu, os alquimistas fugiram por essa floresta carregando o que deu."},

		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Largaram caixas pelo caminho. Escondidas no alto. Ninguém voltou pra buscar."},

		{"nome": "Grimalkin", "retrato": retrato_grimalkin,
		 "texto": "E esse é o plano! Acredito que essas poções tenham a mesma fórmula que a minha."},

		# A PAUSA MAIS LONGA DA CENA, LOGO ANTES DA FRASE QUE DEFINE O JOGO.
		{"narracao": true, "retrato": retrato_iris,
		 "texto": "Íris olha para a trilha."},

		{"nome": "Íris", "retrato": retrato_iris,
		 "texto": "Tente salvar eles, Grimalkin."},
	]


func _ao_entrar(corpo: Node) -> void:
	if not corpo.is_in_group(grupo_do_jogador):
		return
	_jogador_perto = true
	indicador.visible = true


func _ao_sair(corpo: Node) -> void:
	if not corpo.is_in_group(grupo_do_jogador):
		return
	_jogador_perto = false
	indicador.visible = false


func _process(_delta: float) -> void:
	if not _jogador_perto:
		return
	if Input.is_action_just_pressed("interagir"):
		indicador.visible = false
		conversa_pedida.emit()


func _abrir_conversa() -> void:
	if _ja_conversou:
		caixa.iniciar([{
			"nome": "Íris", "retrato": retrato_iris,
			"texto": "Boa viagem, Grimalkin.",
		}])
		return

	_ja_conversou = true
	caixa.iniciar(_falas)


func _ao_terminar() -> void:
	if _jogador_perto:
		indicador.visible = true

	# AS POÇÕES ENTRAM SÓ AGORA, DEPOIS DA FALA QUE EXPLICA DE ONDE VIERAM.
	# A GUARDA EVITA ENTREGAR DE NOVO SE A CONVERSA FOR REPETIDA.
	if not _pocoes_entregues:
		_pocoes_entregues = true
		Estado.falou_com_iris = true
		Estado.ganhar_pocoes(2)
