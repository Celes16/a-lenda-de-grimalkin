extends Area2D
# FIM DE UMA CENA SEM CONTAGEM DE GATINHOS (A ABERTURA COM A ÍRIS).
# BASTA O GRIMALKIN ENCOSTAR PRA IR PRA PRÓXIMA CENA.

## CENA SEGUINTE. ARQUIVO E NÃO PackedScene, PELO MESMO MOTIVO DO PORTAL:
## UM PackedScene CARREGA A CENA SEGUINTE JUNTO COM ESTA, E AS FASES
## ENCADEADAS FARIAM O JOGO INTEIRO SER CARREGADO NA ABERTURA.
@export_file("*.tscn") var cena_seguinte: String = ""
@export var grupo_do_jogador: String = "Player"

# body_entered PODE DISPARAR MAIS DE UMA VEZ ANTES DA TROCA ACONTECER.
var _trocando: bool = false


# O SINAL body_entered JÁ ESTÁ LIGADO A ESTA FUNÇÃO NA CENA level_end.tscn.
func _on_body_entered(body: Node2D) -> void:
	# SÓ O JOGADOR TROCA DE CENA. A MÁSCARA DE COLISÃO JÁ FILTRA HOJE, MAS
	# UM GATINHO OU INIMIGO NA MESMA CAMADA NO FUTURO NÃO PODE PULAR A FASE.
	if _trocando or not body.is_in_group(grupo_do_jogador):
		return
	_trocando = true
	call_deferred("_trocar_cena")


func _trocar_cena() -> void:
	if cena_seguinte == "":
		push_error("levelEnd: campo Cena Seguinte vazio no Inspetor.")
		_trocando = false
		return
	get_tree().change_scene_to_file(cena_seguinte)
