@tool
extends Node2D
# ROBÔ DO VERMIS: FICA PARADO E ATIRA LASERS NO GRIMALKIN QUANDO ELE CHEGA
# PERTO.
#
# CICLO: PARADO -> MIRANDO -> ATIRA -> RECARGA -> PARADO.
# ENQUANTO MIRA, UMA LINHA VERMELHA LIGA O CANO AO GRIMALKIN E O ACOMPANHA.
# NO FIM DA MIRA A LINHA TRAVA E PISCA: A PARTIR DAÍ O TIRO JÁ TEM DIREÇÃO,
# E O JOGADOR SABE PRA ONDE ELE VAI. É ISSO QUE TORNA O LASER DESVIÁVEL.
#
# NÃO PODE SER DESTRUÍDO. O DESAFIO É PASSAR PELO ALCANCE DELE.
#
# COM "Mira Gatinhos" MARCADO (FLORESTA 2), QUANDO O GRIMALKIN ESTÁ FORA DO
# ALCANCE O ROBÔ MIRA NO GATINHO CURADO MAIS PERTO. É O QUE DÁ PESO À ESCOLTA:
# GATINHO SOZINHO NA FRENTE DE UM ROBÔ LEVA TIRO E RECUA; COM O GRIMALKIN AO
# LADO O ROBÔ VOLTA A MIRAR NELE, E DENTRO DA BOLHA DO ESCUDO NINGUÉM É ATINGIDO.
#
# @tool SÓ PRA DESENHAR NO EDITOR O CÍRCULO DO ALCANCE. TODA A LÓGICA FICA
# DESLIGADA DENTRO DO EDITOR.
#
# CENA:
#   Robo (Node2D)              <- a origem fica nos pés
#   ├── Corpo (AnimatedSprite2D)
#   ├── Cano (Marker2D)        <- de onde o laser sai (lado direito)
#   └── Mira (Line2D)

## DISTÂNCIA, EM PIXELS, A PARTIR DA QUAL ELE COMEÇA A MIRAR E ATIRAR.
@export var distancia_ativacao: float = 170.0:
	set(v):
		distancia_ativacao = v
		queue_redraw()
## SEGUNDOS MIRANDO ANTES DE CADA TIRO.
@export var tempo_mira: float = 0.8
## NOS ÚLTIMOS SEGUNDOS DA MIRA A LINHA PARA DE SEGUIR O JOGADOR E PISCA.
@export var tempo_trava: float = 0.25
## SEGUNDOS ENTRE UM TIRO E A PRÓXIMA MIRA.
@export var intervalo: float = 1.4
@export var velocidade_laser: float = 140.0
@export var dano: int = 1
## CENA entidades/laser.tscn.
@export var cena_laser: PackedScene
@export var grupo_do_jogador: String = "Player"
## MARCADO: SEM O GRIMALKIN NO ALCANCE, ATIRA NOS GATINHOS CURADOS.
## NO PARKOUR FICA DESMARCADO (NÃO HÁ GATINHOS LÁ).
@export var mira_gatinhos: bool = false

enum Fase { parado, mirando, recarga }

var fase: Fase = Fase.parado
var _t: float = 0.0
var _direcao: Vector2 = Vector2.RIGHT
var _cano_x: float = 0.0

@onready var corpo: AnimatedSprite2D = $Corpo
@onready var cano: Marker2D = $Cano
@onready var mira: Line2D = $Mira


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_cano_x = absf(cano.position.x)
	mira.visible = false
	corpo.play(&"parado")


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var alvo = _alvo()
	_t += delta

	match fase:
		Fase.parado:
			corpo.play(&"parado")
			if alvo != null:
				fase = Fase.mirando
				_t = 0.0
		Fase.mirando:
			_mirando(alvo)
		Fase.recarga:
			mira.visible = false
			# O QUADRO DO DISPARO FICA UM INSTANTE NA TELA, DEPOIS VOLTA AO NORMAL.
			if _t > 0.15:
				corpo.play(&"parado")
			if _t >= intervalo:
				fase = Fase.parado
				_t = 0.0


func _mirando(alvo) -> void:
	# O JOGADOR SAIU DO ALCANCE ANTES DO TIRO: DESISTE, SEM ATIRAR.
	if alvo == null:
		mira.visible = false
		fase = Fase.parado
		_t = 0.0
		return

	corpo.play(&"carregando")
	var travada := _t >= tempo_mira - tempo_trava
	if not travada:
		_virar_para(alvo.x)
		_direcao = (_ponto_de_mira(alvo) - cano.global_position).normalized()

	mira.visible = not travada or int(_t * 20.0) % 2 == 0
	mira.points = PackedVector2Array([cano.position, cano.position + _direcao * distancia_ativacao])

	if _t >= tempo_mira:
		_atirar()
		mira.visible = false
		corpo.play(&"atirando")
		fase = Fase.recarga
		_t = 0.0


func _atirar() -> void:
	if cena_laser == null:
		push_error("Robo: campo Cena Laser vazio no Inspetor.")
		return
	var l = cena_laser.instantiate()
	l.direcao = _direcao
	l.velocidade = velocidade_laser
	l.dano = dano
	# O LASER VAI PRA CENA E NÃO PRO ROBÔ: COMO FILHO DO ROBÔ ELE ANDARIA
	# JUNTO SE O ROBÔ ESTIVESSE NUMA PLATAFORMA MÓVEL.
	get_tree().current_scene.add_child(l)
	l.global_position = cano.global_position


# O ALVO DESTE QUADRO: O NÓ (GRIMALKIN OU GATINHO) GUARDADO AQUI PRA SABER A
# VELOCIDADE DELE NA HORA DE MIRAR.
var _no_alvo: Node2D = null


# DEVOLVE O CENTRO DO CORPO DO ALVO SE HOUVER UM NO ALCANCE, OU null.
# O GRIMALKIN TEM PRIORIDADE: COM ELE NO ALCANCE, O ROBÔ NUNCA MIRA NUM GATO.
func _alvo():
	_no_alvo = null
	var jogadores := get_tree().get_nodes_in_group(grupo_do_jogador)
	if not jogadores.is_empty():
		var p: Node2D = jogadores[0]
		var corpo_jogador = p.get_node_or_null("CollisionShape2D")
		var centro: Vector2 = corpo_jogador.global_position if corpo_jogador else p.global_position
		if cano.global_position.distance_to(centro) <= distancia_ativacao:
			_no_alvo = p
			return centro

	if not mira_gatinhos:
		return null
	var melhor = null
	var menor := distancia_ativacao
	for g in get_tree().get_nodes_in_group("gato_salvo"):
		var d := cano.global_position.distance_to(g.global_position)
		if d <= menor:
			menor = d
			melhor = g
	if melhor == null:
		return null
	_no_alvo = melhor
	return melhor.global_position


# ONDE O TIRO DEVE IR. NO GRIMALKIN, NO PONTO ONDE ELE ESTÁ: É O LASER
# DESVIÁVEL DO PARKOUR, QUE JÁ FOI TESTADO ASSIM. NO GATINHO, NO PONTO ONDE
# ELE VAI ESTAR QUANDO O LASER CHEGAR: O GATO ANDA RETO E DEVAGAR, E MIRANDO
# ONDE ELE ESTÁ O TIRO SEMPRE PASSA ATRÁS DELE.
func _ponto_de_mira(alvo: Vector2) -> Vector2:
	if _no_alvo == null or _no_alvo.is_in_group(grupo_do_jogador):
		return alvo
	if not ("velocity" in _no_alvo):
		return alvo
	# TEMPO ATÉ O DISPARO (O RESTO DA MIRA) MAIS O TEMPO DE VOO DO LASER.
	var falta_mirar := maxf(tempo_mira - _t, 0.0)
	var voo := cano.global_position.distance_to(alvo) / maxf(velocidade_laser, 1.0)
	var vel: Vector2 = _no_alvo.velocity
	# SÓ A PARTE HORIZONTAL: O GATO ANDA NO CHÃO, E A VELOCIDADE VERTICAL DE UM
	# PULO PEQUENO JOGARIA A MIRA PRO ALTO.
	return alvo + Vector2(vel.x, 0.0) * (falta_mirar + voo)


func _virar_para(x: float) -> void:
	var dir := 1.0 if x >= global_position.x else -1.0
	corpo.flip_h = dir < 0
	cano.position.x = _cano_x * dir


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_arc(Vector2(0, -10), distancia_ativacao, 0, TAU, 48, Color(1, 0.3, 0.35, 0.5), 1.0)
