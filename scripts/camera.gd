extends Camera2D

@export_group("Alvo")
## NOME DO GRUPO EM QUE O JOGADOR ESTÁ. DEIXEI EXPORTADO PORQUE SE UM DIA
## O GRUPO MUDAR, NÃO PRECISA ABRIR O SCRIPT.
@export var grupo_do_alvo: String = "Player"

@export_group("Look-ahead")
## QUANTOS PIXELS A CÂMERA SE ADIANTA NA DIREÇÃO DO MOVIMENTO.
## É ISSO QUE RESOLVE A SENSAÇÃO DE "NÃO VEJO O QUE VEM PELA FRENTE":
## AMPLIA A VISÃO ÚTIL SEM MEXER NA RESOLUÇÃO DO JOGO.
@export var avanco: float = 24.0
## VELOCIDADE COM QUE O AVANÇO SE AJUSTA. MUITO ALTO FICA BRUSCO,
## MUITO BAIXO A CÂMERA PARECE PREGUIÇOSA.
@export var suavidade_avanco: float = 1.5
## ABAIXO DESTA VELOCIDADE O JOGADOR É CONSIDERADO PARADO.
## EVITA A CÂMERA TREMER QUANDO velocity.x FICA EM VALORES MINÚSCULOS.
@export var limiar_parado: float = 5.0

@export_group("Limites")
## ARRASTE AQUI O TileMapLayer DO CENÁRIO E OS LIMITES SÃO CALCULADOS
## SOZINHOS. É O QUE IMPEDE A CÂMERA DE MOSTRAR A ÁREA PRETA FORA DO NÍVEL.
## DEIXE VAZIO SE PREFERIR PREENCHER Limit NO INSPETOR NA MÃO.
@export var tilemap: TileMapLayer
## DESMARCADO: A CÂMERA SOBE O QUANTO O JOGADOR SUBIR. O TileMapLayer SÓ
## CONHECE OS TILES, E NA FLORESTA AS PLATAFORMAS QUE CAEM, A PLATAFORMA
## MÓVEL E O ÚLTIMO BAÚ FICAM ACIMA DO TILE MAIS ALTO: COM O TOPO PRESO NO
## TILE, O GRIMALKIN SUMIA PELA PARTE DE CIMA DA TELA AO SUBIR NELES.
## MARQUE SÓ EM FASE ONDE NADA FICA ACIMA DOS TILES.
@export var limitar_topo: bool = false

var target: Node2D


func _ready() -> void:
	get_target()
	_ajustar_limites()

	# SUAVIZAÇÃO EMBUTIDA DO Camera2D. LIGO AQUI PELO CÓDIGO PARA O SCRIPT
	# FUNCIONAR SOZINHO, SEM DEPENDER DE ALGUÉM LEMBRAR DE MARCAR NO INSPETOR.
	position_smoothing_enabled = true
	position_smoothing_speed = 5.0

	# SEM ISSO A CÂMERA COMEÇA NO CENTRO DA CENA E DESLIZA ATÉ O JOGADOR
	# NO PRIMEIRO SEGUNDO DE JOGO.
	if target:
		global_position = target.global_position
		reset_smoothing()


# _physics_process E NÃO _process: O JOGADOR É UM CharacterBody2D E SE MOVE
# NO PASSO DE FÍSICA. SEGUIR ELE NO FRAME DE DESENHO CAUSA TREMIDA.
func _physics_process(delta: float) -> void:
	# GUARDA CONTRA O ALVO TER SIDO REMOVIDO (MORTE, TROCA DE CENA).
	# SEM ISSO O SCRIPT QUEBRA TODO FRAME DEPOIS QUE O JOGADOR SOME.
	if target == null or not is_instance_valid(target):
		return

	global_position = target.global_position
	_atualizar_avanco(delta)


func _atualizar_avanco(delta: float) -> void:
	# SÓ TENTA LER velocity SE O ALVO REALMENTE TIVER ESSA PROPRIEDADE.
	if not ("velocity" in target):
		return

	var vx: float = target.velocity.x
	var alvo_x := 0.0
	if vx > limiar_parado:
		alvo_x = avanco
	elif vx < -limiar_parado:
		alvo_x = -avanco

	# O lerp FAZ A CÂMERA DESLIZAR ATÉ A NOVA POSIÇÃO EM VEZ DE SALTAR
	# QUANDO O JOGADOR TROCA DE DIREÇÃO.
	offset.x = lerp(offset.x, alvo_x, delta * suavidade_avanco)
	_prender_avanco_nos_limites()


# NO GODOT 4 O offset DO Camera2D É SOMADO DEPOIS DOS LIMITES: ANDANDO PRA
# BORDA DA FASE, O AVANÇO DE 24 PX EMPURRAVA A TELA PRA ALÉM DO limit_right E
# MOSTRAVA O FIM DO CENÁRIO. AQUI O AVANÇO É CORTADO PRA TELA NUNCA PASSAR
# DOS LIMITES.
func _prender_avanco_nos_limites() -> void:
	var meia := get_viewport_rect().size.x * 0.5 / zoom.x
	# CENTRO DA TELA SEM O AVANÇO (get_screen_center_position JÁ INCLUI O offset).
	var centro := get_screen_center_position().x - offset.x
	var minimo := float(limit_left) + meia - centro
	var maximo := float(limit_right) - meia - centro
	if minimo <= maximo:
		offset.x = clampf(offset.x, minimo, maximo)


func _ajustar_limites() -> void:
	if tilemap == null or tilemap.tile_set == null:
		return

	var rect := tilemap.get_used_rect()
	if rect.size == Vector2i.ZERO:
		return

	var meio_tile := Vector2(tilemap.tile_set.tile_size) * 0.5
	# map_to_local DEVOLVE O CENTRO DA CÉLULA, ENTÃO TIRO MEIO TILE
	# PARA CHEGAR NO CANTO. rect.end É UMA CÉLULA DEPOIS DA ÚLTIMA,
	# LOGO O CANTO DELA É A BORDA DIREITA/INFERIOR DO CENÁRIO.
	var canto_sup_esq := tilemap.to_global(tilemap.map_to_local(rect.position) - meio_tile)
	var canto_inf_dir := tilemap.to_global(tilemap.map_to_local(rect.end) - meio_tile)

	limit_left = int(canto_sup_esq.x)
	limit_right = int(canto_inf_dir.x)
	limit_bottom = int(canto_inf_dir.y)
	if limitar_topo:
		limit_top = int(canto_sup_esq.y)


func get_target():
	var nodes := get_tree().get_nodes_in_group(grupo_do_alvo)
	if nodes.size() == 0:
		push_error("Jogador não encontrado no grupo \"%s\"" % grupo_do_alvo)
		return
	target = nodes[0]
