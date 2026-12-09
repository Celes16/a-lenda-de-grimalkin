extends Area2D
# PORTA DO LABORATÓRIO DO VERMIS: FIM DO QUE EXISTE DO JOGO POR ENQUANTO.
# O GRIMALKIN ENCOSTA, UMA NARRAÇÃO CURTA DESCREVE A PORTA, A TELA ESCURECE,
# "CONTINUA..." APARECE E O JOGO VOLTA AO MENU.
#
# QUANDO A CENA DO LABORATÓRIO EXISTIR, BASTA TROCAR ESTE NÓ POR UM levelEnd
# APONTANDO PRA ELA.
#
# CENA:
#   FimCapitulo (Area2D)        <- camada 4 (level), máscara 2 (jogador)
#   ├── CollisionShape2D
#   └── Escuro (CanvasLayer, layer 20)
#       ├── Cor (ColorRect)     <- tela inteira, preto
#       └── Texto (Label)       <- "CONTINUA..."

@export var retrato_grimalkin: Texture2D
@export_file("*.tscn") var cena_menu: String = "res://scene/menu_inicial.tscn"

const FALAS := [
	{"narracao": true, "texto": "Uma porta de aço com o rosto do Vermis em cima. Pelas duas janelas redondas sai a mesma luz verde da torre."},
	{"narracao": true, "texto": "Do outro lado, alguma coisa borbulha."},
	{"quem": "grimalkin", "texto": "O caldeirão está aí dentro."},
]

var _foi: bool = false

@onready var cor: ColorRect = $Escuro/Cor
@onready var texto: Label = $Escuro/Texto


func _ready() -> void:
	cor.color.a = 0.0
	texto.modulate.a = 0.0
	body_entered.connect(_ao_entrar)


func _ao_entrar(c: Node) -> void:
	if _foi or not c.is_in_group("Player"):
		return
	_foi = true
	var caixa = get_tree().current_scene.get_node_or_null("CaixaDialogo")
	if caixa:
		var linhas: Array = []
		for l in FALAS:
			if l.get("quem", "") == "grimalkin":
				linhas.append({"nome": "Grimalkin", "retrato": retrato_grimalkin, "texto": l["texto"]})
			else:
				linhas.append(l)
		caixa.iniciar(linhas)
		await caixa.dialogo_terminou
	if c.has_method("congelar"):
		c.congelar(true)
	var t := create_tween()
	t.tween_property(cor, "color:a", 1.0, 1.2)
	t.tween_property(texto, "modulate:a", 1.0, 0.8)
	t.tween_interval(2.5)
	await t.finished
	# SEM JOGO SALVO AINDA: VOLTAR AO MENU RECOMEÇA DO ZERO, COMO O BOTÃO DA PAUSA.
	Estado.resetar()
	get_tree().change_scene_to_file(cena_menu)
