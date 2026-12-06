extends Area2D

@export var proxima_cena: PackedScene


func _on_body_entered(_body: Node2D) -> void:
	call_deferred("load_next_scene")


func load_next_scene() -> void:
	if proxima_cena == null:
		push_error("levelEnd: campo Proxima Cena vazio no Inspetor.")
		return
	get_tree().change_scene_to_packed(proxima_cena)
