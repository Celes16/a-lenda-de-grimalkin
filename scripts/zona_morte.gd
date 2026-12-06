extends Area2D

@export var grupo_do_jogador: String = "Player"


func _ready() -> void:
	body_entered.connect(_ao_cair)


func _ao_cair(corpo: Node) -> void:
	if not corpo.is_in_group(grupo_do_jogador):
		return

	if not corpo.has_method("matar"):
		push_error("ZonaMorte: %s não tem matar()." % corpo.name)
		return
	corpo.matar()
