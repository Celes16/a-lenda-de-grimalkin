extends Area2D
# PORTAL DE SAÍDA DO TRECHO.
#
# NÃO TRANCA: CONTA. QUEM ATRAVESSA INCOMPLETO PASSA MESMO ASSIM, E A
# CONSEQUÊNCIA APARECE NA FOGUEIRA E NO FINAL. ASSIM NENHUMA COMBINAÇÃO
# DE ERROS PODE DEIXAR O TRECHO IMPOSSÍVEL.
#
# CENA:
#   Portal (Area2D)              <- ENTRA NO GRUPO "portal" SOZINHO
#   ├── AnimatedSprite2D
#   ├── CollisionShape2D
#   └── Aviso (Label)            <- Visible desmarcado, Visibility Layer 1 LIGADA

## QUANTOS GATINHOS ESTE TRECHO TEM. SERVE SÓ PRA CONTAR QUANTOS
## FICARAM PRA TRÁS -- NÃO IMPEDE A PASSAGEM.
## 0 = CONTA SOZINHO OS ZUMBIS DA CENA. É O PADRÃO PORQUE O NÚMERO DIGITADO
## À MÃO JÁ DESCOLOU DA CENA UMA VEZ: O PORTAL DIZIA 4 E A FLORESTA TINHA 5,
## E O QUINTO GATO DEIXADO PRA TRÁS NÃO ENTRAVA NA CONTA.
@export var gatinhos_do_trecho: int = 0
## CENA SEGUINTE (O ACAMPAMENTO). ARQUIVO E NÃO PackedScene: UM PackedScene
## CARREGA A CENA SEGUINTE JUNTO COM ESTA. COM AS FASES ENCADEADAS, O JOGO
## INTEIRO SERIA CARREGADO NA ABERTURA, E UMA CENA QUE APONTASSE DE VOLTA
## PRA UMA ANTERIOR CRIARIA UMA DEPENDÊNCIA CIRCULAR QUE O GODOT NÃO CARREGA.
@export_file("*.tscn") var cena_seguinte: String = ""
@export var grupo_do_jogador: String = "Player"

var _jogador_perto: bool = false
var _atravessando: bool = false

@onready var aviso: Label = $Aviso


func _ready() -> void:
	add_to_group("portal")

	var total: int = gatinhos_do_trecho
	if total <= 0:
		# OS ZUMBIS ENTRAM NO GRUPO NO _enter_tree DELES, QUE O GODOT RODA
		# ANTES DE QUALQUER _ready. POR ISSO A CONTAGEM JÁ VÊ TODOS AQUI.
		total = get_tree().get_nodes_in_group("zumbi").size()
	Estado.total_do_trecho = total
	Estado.marcar_inicio_do_trecho()

	aviso.visible = false
	body_entered.connect(func(c): if c.is_in_group(grupo_do_jogador): _jogador_perto = true)
	body_exited.connect(func(c): if c.is_in_group(grupo_do_jogador): _jogador_perto = false)


func _process(_delta: float) -> void:
	if _atravessando or not _jogador_perto:
		return
	if Input.is_action_just_pressed("interagir"):
		_atravessar()


func _atravessar() -> void:
	# CHECA ANTES DE FECHAR A CONTA: SEM DESTINO, O TRECHO SERIA CONFIRMADO
	# E O JOGADOR CONTINUARIA PARADO NA MESMA CENA.
	if cena_seguinte == "":
		push_error("Portal: campo Cena Seguinte vazio no Inspetor.")
		return

	_atravessando = true

	# REGISTRA QUEM FICOU, SEM IMPEDIR A PASSAGEM. UMA PORTA TRANCADA
	# DIRIA "VOCÊ NÃO PODE"; ISSO DIZ "VOCÊ DEIXOU".
	# TIPO int ESCRITO À MÃO: COM := O EDITOR ÀS VEZES NÃO CONSEGUE DEDUZIR
	# O TIPO DE UM MÉTODO DO AUTOLOAD AO ABRIR O PROJETO E ACUSA ERRO.
	var faltam: int = Estado.faltam_no_trecho()
	if faltam > 0:
		aviso.text = "Um ainda dorme." if faltam == 1 else "%d ainda dormem." % faltam
		aviso.visible = true
		await get_tree().create_timer(2.0).timeout

	Estado.confirmar_trecho()
	get_tree().change_scene_to_file(cena_seguinte)
