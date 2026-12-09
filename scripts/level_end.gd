extends Area2D
# FIM DE UMA CENA SEM CONTAGEM DE GATINHOS (A ABERTURA COM A ÍRIS).
# BASTA O GRIMALKIN ENCOSTAR PRA IR PRA PRÓXIMA CENA.

## CENA SEGUINTE. ARQUIVO E NÃO PackedScene, PELO MESMO MOTIVO DO PORTAL:
## UM PackedScene CARREGA A CENA SEGUINTE JUNTO COM ESTA, E AS FASES
## ENCADEADAS FARIAM O JOGO INTEIRO SER CARREGADO NA ABERTURA.
@export_file("*.tscn") var cena_seguinte: String = ""
@export var grupo_do_jogador: String = "Player"

## TRANCADA: ENCOSTAR NÃO TROCA DE CENA, SÓ EMITE barrada. O ACAMPAMENTO USA
## ISSO PRA SEGURAR O GRIMALKIN ATÉ ELE RECEBER O ESCUDO. FICA FORA DO
## INSPETOR DE PROPÓSITO: QUEM DECIDE É O SCRIPT DA CENA, NÃO UM CAMPO
## ESQUECIDO MARCADO.
var trancada: bool = false

## O GRIMALKIN ENCOSTOU COM A SAÍDA TRANCADA.
signal barrada

# body_entered PODE DISPARAR MAIS DE UMA VEZ ANTES DA TROCA ACONTECER.
var _trocando: bool = false


# O SINAL body_entered JÁ ESTÁ LIGADO A ESTA FUNÇÃO NA CENA level_end.tscn.
func _on_body_entered(body: Node2D) -> void:
	# SÓ O JOGADOR TROCA DE CENA. A MÁSCARA DE COLISÃO JÁ FILTRA HOJE, MAS
	# UM GATINHO OU INIMIGO NA MESMA CAMADA NO FUTURO NÃO PODE PULAR A FASE.
	if _trocando or not body.is_in_group(grupo_do_jogador):
		return
	if trancada:
		barrada.emit()
		return
	_trocando = true
	call_deferred("_trocar_cena")


func _trocar_cena() -> void:
	if cena_seguinte == "":
		push_error("levelEnd: campo Cena Seguinte vazio no Inspetor.")
		_trocando = false
		return
	# NOVO PONTO DE RETOMADA: MORRER NA CENA SEGUINTE VOLTA PRA ESTE ESTADO.
	# SEM ISSO, MORRER NO PARKOUR VOLTAVA PRA FOTO TIRADA NO PORTAL DA
	# FLORESTA, ANTES DO ACAMPAMENTO, E O GRIMALKIN PERDIA O ESCUDO.
	Estado.marcar_inicio_do_trecho()
	get_tree().change_scene_to_file(cena_seguinte)
