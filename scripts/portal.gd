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
#   └── Aviso (Label)            <- Position y = -40, Visible desmarcado

## QUANTOS GATINHOS ESTE TRECHO TEM. SERVE SÓ PRA CONTAR QUANTOS
## FICARAM PRA TRÁS -- NÃO IMPEDE A PASSAGEM.
@export var gatinhos_do_trecho: int = 4
## CENA DO ACAMPAMENTO (A FOGUEIRA COM OS SALVOS).
@export var proxima_cena: PackedScene
@export var grupo_do_jogador: String = "Player"

var _jogador_perto: bool = false
var _atravessando: bool = false

@onready var aviso: Label = $Aviso


func _ready() -> void:
	add_to_group("portal")
	Estado.total_do_trecho = gatinhos_do_trecho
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
	_atravessando = true

	# REGISTRA QUEM FICOU, SEM IMPEDIR A PASSAGEM. UMA PORTA TRANCADA
	# DIRIA "VOCÊ NÃO PODE"; ISSO DIZ "VOCÊ DEIXOU".
	var faltam := Estado.faltam_no_trecho()
	if faltam > 0:
		aviso.text = "Um ainda dorme." if faltam == 1 else "%d ainda dormem." % faltam
		aviso.visible = true
		await get_tree().create_timer(2.0).timeout

	Estado.confirmar_trecho()
	if proxima_cena:
		get_tree().change_scene_to_packed(proxima_cena)
