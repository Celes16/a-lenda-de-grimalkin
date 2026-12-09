extends CharacterBody2D
# RATO CIBORGUE: GUARDA DO VERMIS NO VILAREJO. PATRULHA, E QUANDO O GRIMALKIN
# CHEGA PERTO, PARA, MIRA E DISPARA UMA RAJADA COM O BRAÇO-CANHÃO.
#
# DIFERENTE DO ROBÔ, ELE PODE SER DERRUBADO: 3 GOLPES E ELE VIRA SUCATA. ASSIM
# O JOGADOR ESCOLHE ENTRE DESVIAR, ENFRENTAR OU USAR A BOLHA DO ESCUDO (QUE
# DESFAZ OS TIROS, MAS NÃO EMPURRA O RATO).
#
# CICLO: patrulha -> mirando (A LINHA VERMELHA SEGUE O GRIMALKIN E, NO FIM,
# TRAVA E PISCA) -> rajada -> recarga -> patrulha.
# OS TIROS SÃO O MESMO laser.tscn DOS ROBÔS: A BOLHA DESFAZ, E UM TIRO QUE
# PASSA POR UM GATINHO CURADO TAMBÉM O ASSUSTA.
#
# NAVEGAÇÃO IGUAL À DO ZUMBI (test_move): VIRA NA PAREDE E NA BEIRADA, ENTÃO
# PODE FICAR EM CIMA DE TERRAÇO E TOLDO SEM CAIR. NÃO PULA DEGRAU.
#
# CENA:
#   RatoCiborgue (CharacterBody2D)  <- camada 3 (inimigos), máscara 1 (chão)
#   ├── AnimatedSprite2D
#   ├── CollisionShape2D
#   ├── Hitbox (Area2D)             <- máscara 2: dano por contato no Grimalkin
#   ├── Cano (Marker2D)             <- ponta do canhão, lado direito
#   └── Mira (Line2D)

enum Fase { patrulha, mirando, recarga, hurt, quebrado }

@export_group("Movimento")
@export var velocidade: float = 32.0
## QUANTOS PIXELS PRA CADA LADO DO PONTO ONDE ELE NASCEU.
@export var raio_patrulha: float = 40.0

@export_group("Tiro")
## A QUE DISTÂNCIA (DO CANO AO CENTRO DO GRIMALKIN) ELE COMEÇA A MIRAR.
@export var distancia_tiro: float = 150.0
## SEGUNDOS MIRANDO ANTES DA RAJADA. NOS ÚLTIMOS tempo_trava A MIRA PARA DE
## SEGUIR O GRIMALKIN E PISCA: É O AVISO PRA ELE SAIR DA LINHA.
@export var tempo_mira: float = 0.7
@export var tempo_trava: float = 0.25
@export var tiros_por_rajada: int = 2
@export var entre_tiros: float = 0.2
## SEGUNDOS ENTRE O FIM DE UMA RAJADA E A PRÓXIMA MIRA.
@export var intervalo: float = 1.6
@export var velocidade_tiro: float = 150.0
@export var dano: int = 1
## CENA DO TIRO (entidades/laser.tscn).
@export var cena_tiro: PackedScene

@export_group("Combate")
@export var vida_maxima: int = 3
@export var grupo_do_jogador: String = "Player"

const QUEDA_PATRULHA := 18.0
const PASSO_TESTE := 2.0
const RECUO := 12.0
const FREIO := 400.0
const TEMPO_HURT := 0.3

signal quebrou

var fase: Fase = Fase.patrulha
var vida: int
var direcao: int = 1

var _origem_x: float
var _t: float = 0.0
var _mira_dir: Vector2 = Vector2.RIGHT
var _tiros_restantes: int = 0
var _cano_x: float = 0.0
var _meia_largura: float = 5.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox
@onready var cano: Marker2D = $Cano
@onready var mira: Line2D = $Mira
@onready var forma: CollisionShape2D = $CollisionShape2D


func _enter_tree() -> void:
	add_to_group("rato")


func _ready() -> void:
	vida = vida_maxima
	_origem_x = global_position.x
	_cano_x = absf(cano.position.x)
	if forma.shape is CapsuleShape2D:
		_meia_largura = (forma.shape as CapsuleShape2D).radius
	mira.visible = false
	_atualizar_lado()
	anim.play(&"walk")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_t += delta

	match fase:
		Fase.patrulha:
			_patrulhar()
		Fase.mirando:
			_mirando()
		Fase.recarga:
			_recarga()
		Fase.hurt:
			velocity.x = move_toward(velocity.x, 0.0, FREIO * delta)
			if _t >= TEMPO_HURT:
				_voltar_a_patrulha()
		Fase.quebrado:
			velocity.x = 0.0
			if _t >= 1.0:
				queue_free()

	move_and_slide()
	_dano_por_contato()


# ──────────────────────────────────────────────── fases

func _patrulhar() -> void:
	if _alvo() != null:
		fase = Fase.mirando
		_t = 0.0
		velocity.x = 0.0
		return

	var desloc := global_position.x - _origem_x
	if absf(desloc) > raio_patrulha and signf(desloc) == float(direcao):
		_virar()
	if _bloqueado(direcao):
		if _bloqueado(-direcao):
			velocity.x = 0.0
			_tocar(&"mirando")
			return
		# MESMA REGRA DO ZUMBI: O TERRITÓRIO PASSA A TERMINAR NO OBSTÁCULO.
		_origem_x = global_position.x - direcao * raio_patrulha
		_virar()
	velocity.x = direcao * velocidade
	_tocar(&"walk")


func _mirando() -> void:
	velocity.x = 0.0
	var alvo = _alvo()
	# O GRIMALKIN SAIU DO ALCANCE ANTES DO TIRO: DESISTE.
	if alvo == null:
		mira.visible = false
		_voltar_a_patrulha()
		return
	_tocar(&"mirando")
	var travada := _t >= tempo_mira - tempo_trava
	if not travada:
		_encarar(alvo.x)
		_mira_dir = (alvo - cano.global_position).normalized()
	mira.visible = not travada or int(_t * 20.0) % 2 == 0
	mira.points = PackedVector2Array([cano.position, cano.position + _mira_dir * distancia_tiro])
	if _t >= tempo_mira:
		mira.visible = false
		_tiros_restantes = tiros_por_rajada
		fase = Fase.recarga
		_t = entre_tiros   # O PRIMEIRO TIRO SAI NESTE QUADRO


func _recarga() -> void:
	velocity.x = 0.0
	if _tiros_restantes > 0:
		if _t >= entre_tiros:
			_atirar()
			_tiros_restantes -= 1
			_t = 0.0
		return
	if _t > 0.15:
		_tocar(&"mirando")
	if _t >= intervalo:
		_voltar_a_patrulha()


func _voltar_a_patrulha() -> void:
	fase = Fase.patrulha
	_t = 0.0
	mira.visible = false


func _atirar() -> void:
	_tocar(&"atirando", true)
	if cena_tiro == null:
		push_error("RatoCiborgue: campo Cena Tiro vazio no Inspetor.")
		return
	var l = cena_tiro.instantiate()
	l.direcao = _mira_dir
	l.velocidade = velocidade_tiro
	l.dano = dano
	# O TIRO VAI PRA CENA, NÃO PRO RATO: COMO FILHO DELE, ANDARIA JUNTO.
	get_tree().current_scene.add_child(l)
	l.global_position = cano.global_position


# ──────────────────────────────────────────────── interface pública

## GOLPE DO GRIMALKIN. origem_x É O CENTRO DE QUEM BATEU.
func receber_dano(qtd: int, origem_x: float = INF) -> void:
	if fase == Fase.quebrado:
		return
	vida -= qtd
	mira.visible = false
	if vida <= 0:
		_quebrar()
		return
	fase = Fase.hurt
	_t = 0.0
	_tocar(&"hurt", true)
	var dir := -float(direcao)
	if not is_inf(origem_x):
		dir = 1.0 if global_position.x >= origem_x else -1.0
	velocity.x = dir * sqrt(2.0 * FREIO * RECUO)


func esta_quebrado() -> bool:
	return fase == Fase.quebrado


# ──────────────────────────────────────────────── auxiliares

func _quebrar() -> void:
	fase = Fase.quebrado
	_t = 0.0
	velocity = Vector2.ZERO
	_tocar(&"quebrado", true)
	# SEM COLISÃO NENHUMA: A SUCATA NÃO BLOQUEIA O CAMINHO NEM LEVA GOLPE.
	collision_layer = 0
	hitbox.set_deferred("monitoring", false)
	quebrou.emit()


# CENTRO DO GRIMALKIN SE ELE ESTIVER NO ALCANCE, OU null.
func _alvo():
	var jogadores := get_tree().get_nodes_in_group(grupo_do_jogador)
	if jogadores.is_empty():
		return null
	var p: Node2D = jogadores[0]
	var corpo_jogador = p.get_node_or_null("CollisionShape2D")
	var centro: Vector2 = corpo_jogador.global_position if corpo_jogador else p.global_position
	if cano.global_position.distance_to(centro) > distancia_tiro:
		return null
	return centro


func _bloqueado(dir: int) -> bool:
	if not is_on_floor():
		return false
	var passo := Vector2(dir * (_meia_largura + PASSO_TESTE), 0.0)
	if test_move(global_transform, passo):
		return true
	return not test_move(global_transform.translated(passo), Vector2(0.0, QUEDA_PATRULHA))


func _encarar(x: float) -> void:
	var dir := 1 if x >= global_position.x else -1
	if dir != direcao:
		direcao = dir
		_atualizar_lado()


func _virar() -> void:
	direcao *= -1
	_atualizar_lado()


func _atualizar_lado() -> void:
	anim.flip_h = direcao < 0
	cano.position.x = _cano_x * direcao
	hitbox.position.x = absf(hitbox.position.x) * direcao


# TOCA SÓ SE FOR OUTRA ANIMAÇÃO. reiniciar: TOCA DO COMEÇO MESMO SE JÁ FOR ELA
# (O CLARÃO DE CADA TIRO DA RAJADA).
func _tocar(nome: StringName, reiniciar := false) -> void:
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(nome):
		return
	if reiniciar or anim.animation != nome:
		anim.play(nome)
		if reiniciar:
			anim.frame = 0


func _dano_por_contato() -> void:
	if fase == Fase.quebrado:
		return
	for c in hitbox.get_overlapping_bodies():
		if c.is_in_group(grupo_do_jogador) and c.has_method("receber_dano"):
			c.receber_dano(dano, global_position.x)
