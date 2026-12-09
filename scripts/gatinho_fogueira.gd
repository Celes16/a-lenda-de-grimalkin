extends Area2D
# UM GATO SALVO PARADO NA FOGUEIRA.
#
# NÃO DECIDE SOZINHO QUANDO CONVERSAR: QUEM FAZ ISSO É O acampamento.gd, QUE
# ESCOLHE O GATO MAIS PERTO DO GRIMALKIN. COM CADA GATO OUVINDO A TECLA E POR
# CONTA PRÓPRIA, DOIS GATOS LADO A LADO ABRIRIAM CONVERSA AO MESMO TEMPO.
#
# CENA:
#   GatinhoFogueira (Area2D)      <- camada 0, máscara 2 (só sente o jogador)
#   ├── Corpo (AnimatedSprite2D)  <- montado pelo script a partir da folha
#   ├── CollisionShape2D          <- alcance da conversa
#   └── Indicador (Label)         <- o "E" em cima da cabeça, ou "!" no gato
#                                    que tem o presente pra entregar

@export var grupo_do_jogador: String = "Player"

## O DICIONÁRIO DO PERSONAGEM, VINDO DO FalasFogueira.
var personagem: Dictionary = {}
## JÁ CONVERSOU UMA VEZ NESTA VISITA AO ACAMPAMENTO.
var conversou: bool = false
## true NO GATO QUE AINDA TEM O AMULETO PRA ENTREGAR. ELE MOSTRA UM "!" MESMO
## COM O GRIMALKIN LONGE: É O QUE DIZ AO JOGADOR COM QUEM ELE PRECISA FALAR.
var destaque: bool = false

var _jogador_perto: bool = false

@onready var corpo: AnimatedSprite2D = $Corpo
@onready var indicador: Label = $Indicador


func _ready() -> void:
	indicador.visible = false
	body_entered.connect(_ao_entrar)
	body_exited.connect(_ao_sair)


## CHAMADO PELO ACAMPAMENTO LOGO DEPOIS DE INSTANCIAR.
func configurar(p: Dictionary) -> void:
	personagem = p
	name = "Gato_%s" % p["id"]

	var folha: Texture2D = load(p["sprite"])
	var altura := folha.get_height()
	var aberto := AtlasTexture.new()
	aberto.atlas = folha
	aberto.region = Rect2(0, 0, 16, altura)
	var piscando := AtlasTexture.new()
	piscando.atlas = folha
	piscando.region = Rect2(16, 0, 16, altura)

	var quadros := SpriteFrames.new()
	quadros.set_animation_speed(&"default", 6.0)
	# DURAÇÃO SORTEADA DOS OLHOS ABERTOS: COM O MESMO VALOR, TODOS OS GATOS
	# PISCARIAM JUNTOS, E ISSO CHAMA MAIS ATENÇÃO DO QUE NENHUM PISCAR.
	quadros.add_frame(&"default", aberto, randf_range(10.0, 20.0))
	quadros.add_frame(&"default", piscando, 1.0)
	corpo.sprite_frames = quadros
	corpo.play(&"default")
	corpo.frame_progress = randf()


## A CAUDA FICA DO LADO OPOSTO AO FOGO. O DESENHO TEM A CAUDA À DIREITA.
func ajustar_lado(x_da_fogueira: float) -> void:
	corpo.flip_h = x_da_fogueira > global_position.x


## O PRIMEIRO QUADRO SERVE DE RETRATO NA CAIXA DE DIÁLOGO.
func retrato() -> Texture2D:
	return corpo.sprite_frames.get_frame_texture(&"default", 0)


func jogador_perto() -> bool:
	return _jogador_perto


## sim: MOSTRA O "E". pode_destacar: FALSE ENQUANTO HÁ CONVERSA ABERTA, PRA
## O "!" NÃO FICAR ACESO ATRÁS DA CAIXA DE DIÁLOGO.
func mostrar_indicador(sim: bool, pode_destacar: bool = true) -> void:
	# PERTO, O "E" DE SEMPRE (A TECLA DA CONVERSA). LONGE, O "!" DO PRESENTE.
	indicador.visible = sim or (destaque and pode_destacar)
	indicador.text = "E" if sim else "!"


func _ao_entrar(c: Node) -> void:
	if c.is_in_group(grupo_do_jogador):
		_jogador_perto = true


func _ao_sair(c: Node) -> void:
	if c.is_in_group(grupo_do_jogador):
		_jogador_perto = false
