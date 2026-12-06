extends CharacterBody2D

# GATO CONTROLADO PELO SORO DO VERMIS.
# TRÊS ESTADOS SÓ: walk, hurt, tonto.
#
# A MESMA CENA SERVE PROS DOIS COMPORTAMENTOS -- MARQUE "persegue" NO
# INSPETOR PRA VIRAR INIMIGO DE CHÃO. PERSEGUIR USA A MESMA ANIMAÇÃO DE
# ANDAR, POR ISSO NÃO PRECISA DE UM ESTADO PRÓPRIO.
#
# REGRA DE LEVEL DESIGN: NUNCA PONHA UM PERSEGUIDOR EM PLATAFORMA
# FLUTUANTE. ELE CAI, OU TRAVA NA BEIRADA TREMENDO.

enum ZumbiState {
	walk,
	hurt,
	tonto
}

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
# Area2D QUE CAUSA DANO POR CONTATO. OPCIONAL: SEM ELA O ZUMBI
# É INOFENSIVO, MAS O RESTO FUNCIONA.
@onready var hitbox: Area2D = get_node_or_null("Hitbox")

@export_group("Identidade")
## ÚNICO EM TODO O JOGO. É O QUE DECIDE QUAL FALA ELE TEM NA FOGUEIRA.
## NA FLORESTA: floresta_gato_01 ... floresta_gato_04
@export var id: String = ""

@export_group("Comportamento")
## DESMARCADO: SÓ PATRULHA, NUNCA SAI DO BLOCO. USE EM PLATAFORMA.
## MARCADO: PERSEGUE O GRIMALKIN. USE EM TRECHO PLANO, GUARDANDO BAÚ.
@export var persegue: bool = false
@export var velocidade: float = 45.0
## QUANTOS PIXELS PRA CADA LADO DO PONTO ONDE ELE NASCEU.
## DEIXE MENOR QUE A PLATAFORMA, SENÃO ELE ANDA ATÉ A BORDA E CAI.
@export var raio_patrulha: float = 60.0
@export var alcance_visao: float = 160.0

@export_group("Combate")
## QUANTOS GOLPES AGUENTA ANTES DE CAIR TONTO.
@export var vida_maxima: int = 6
@export var dano: int = 1
## JANELA EM QUE A CURA É POSSÍVEL. DEPOIS DISSO ELE SE LEVANTA.
@export var tempo_tonto: float = 10.0

@export_group("Ao ser curado")
## CENA gato_salvo.tscn -- ele sai andando em direção ao portal.
@export var cena_gato_salvo: PackedScene

# USADO SÓ SE A ANIMAÇÃO hurt NÃO EXISTIR. SEM O PLANO B O ESTADO TRAVA.
const HURT_FALLBACK = 0.25
# EMPURRÃO PRA TRÁS AO LEVAR GOLPE. DÁ PESO AO ATAQUE E AFASTA O ZUMBI
# O SUFICIENTE PRO GRIMALKIN NÃO TOMAR DANO POR ENCOSTAR NELE.
const RECUO = 70.0

signal ficou_tonto
signal acordou
signal foi_curado(id: String)

var status: ZumbiState
var vida: int
var direcao: int = 1

var _origem_x: float
var _tempo_estado: float = 0.0
var _duracao_estado: float = 0.0
var _jogador: Node2D = null


func _ready() -> void:
	_origem_x = global_position.x
	vida = vida_maxima
	if hitbox:
		hitbox.body_entered.connect(_ao_encostar)
	go_to_walk_state()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	match status:
		ZumbiState.walk:
			walk_state()
		ZumbiState.hurt:
			hurt_state(delta)
		ZumbiState.tonto:
			tonto_state(delta)

	move_and_slide()


# ──────────────────────────────────────────────── transições

func go_to_walk_state():
	status = ZumbiState.walk
	play("walk")


func go_to_hurt_state():
	status = ZumbiState.hurt
	play("hurt")
	_tempo_estado = 0.0
	_duracao_estado = _duracao_da_anim("hurt", HURT_FALLBACK)
	velocity.x = -direcao * RECUO


func go_to_tonto_state():
	status = ZumbiState.tonto
	play("tonto")
	_tempo_estado = 0.0
	velocity.x = 0.0
	# DESLIGA O DANO POR CONTATO: ENCOSTAR NUM GATO CAÍDO PRA CURAR
	# NÃO PODE MACHUCAR O GRIMALKIN. SEM ISSO A CURA SERIA IMPOSSÍVEL
	# SEM TOMAR DANO.
	if hitbox:
		hitbox.monitoring = false
	ficou_tonto.emit()


# ──────────────────────────────────────────────── estados

func walk_state():
	# PERSEGUIR E PATRULHAR COMPARTILHAM O ESTADO PORQUE USAM A MESMA
	# ANIMAÇÃO. SÓ MUDA QUEM DECIDE A DIREÇÃO E A VELOCIDADE.
	if persegue and _ve_jogador():
		direcao = signi(int(_jogador.global_position.x - global_position.x))
		_atualizar_flip()
		velocity.x = direcao * velocidade * 1.4   # CORRE MAIS QUE PATRULHA
		return

	velocity.x = direcao * velocidade

	# SÓ VIRA SE ESTIVER INDO PRA FORA DO TERRITÓRIO. SEM A CHECAGEM DE
	# DIREÇÃO, ELE VIRA TODO FRAME ENQUANTO ESTIVER ALÉM DO RAIO --
	# UM PASSO NÃO BASTA PRA VOLTAR PRA DENTRO, E ELE TREME NO LUGAR.
	var deslocamento := global_position.x - _origem_x
	if absf(deslocamento) > raio_patrulha and signi(int(deslocamento)) == direcao:
		virar()
	elif is_on_wall():
		virar()


func hurt_state(delta: float):
	velocity.x = move_toward(velocity.x, 0, velocidade * 2)
	_tempo_estado += delta
	if _tempo_estado >= _duracao_estado:
		go_to_walk_state()


func tonto_state(delta: float):
	# ESTÁTICO NO CHÃO PELOS 10 SEGUNDOS. É A JANELA DA CURA.
	velocity.x = 0.0
	_tempo_estado += delta
	if _tempo_estado >= tempo_tonto:
		# ACORDA FERIDO: UM GOLPE DERRUBA DE NOVO.
		# O JOGADOR PERDEU TEMPO, NÃO PROGRESSO.
		vida = 1
		if hitbox:
			hitbox.monitoring = true
		acordou.emit()
		go_to_walk_state()


# ──────────────────────────────────────────────── interface pública

func esta_tonto() -> bool:
	return status == ZumbiState.tonto


## SEGUNDOS QUE FALTAM ANTES DELE SE LEVANTAR. USE NA HUD.
func segundos_restantes() -> float:
	if status != ZumbiState.tonto:
		return 0.0
	return maxf(tempo_tonto - _tempo_estado, 0.0)


func receber_dano(qtd: int, _vindo_de: float = 0.0) -> void:
	if status == ZumbiState.tonto:
		return   # JÁ ESTÁ CAÍDO, NÃO HÁ O QUE BATER

	vida -= qtd
	if vida <= 0:
		go_to_tonto_state()
	else:
		go_to_hurt_state()


## CHAMADO PELO GRIMALKIN DEPOIS DE SEGURAR E POR 3 SEGUNDOS.
func curar() -> void:
	if status != ZumbiState.tonto:
		return

	# INSTANCIA O GATINHO CURADO NA MESMA POSIÇÃO, JÁ COM A PALETA QUENTE.
	# O PAI É A CENA, NÃO ESTE NÓ -- SENÃO ELE SERIA APAGADO JUNTO NO
	# queue_free() LOGO ABAIXO.
	if cena_gato_salvo:
		var g := cena_gato_salvo.instantiate()
		get_parent().add_child(g)
		g.global_position = global_position
		# O ID VIAJA COM ELE ATÉ A FOGUEIRA: É O QUE DECIDE QUAL FALA
		# ESTE GATINHO VAI TER LÁ.
		if "id" in g:
			g.id = id

	foi_curado.emit(id)
	queue_free()


# ──────────────────────────────────────────────── auxiliares

func _ao_encostar(corpo: Node) -> void:
	if status == ZumbiState.tonto:
		return
	if corpo.has_method("receber_dano"):
		corpo.receber_dano(dano, global_position.x)


func _ve_jogador() -> bool:
	var alvos := get_tree().get_nodes_in_group("Player")
	if alvos.is_empty():
		return false

	var p: Node2D = alvos[0]
	if global_position.distance_to(p.global_position) > alcance_visao:
		return false

	_jogador = p
	return true


func virar() -> void:
	direcao *= -1
	_atualizar_flip()


func _atualizar_flip() -> void:
	anim.flip_h = direcao < 0
	# A ÁREA DE DANO ACOMPANHA O LADO PRA ONDE ELE OLHA.
	if hitbox:
		hitbox.position.x = absf(hitbox.position.x) * direcao


# LÊ A DURAÇÃO REAL DA ANIMAÇÃO EM VEZ DE CHUTAR UM NÚMERO.
# SE VOCÊ TROCAR O FPS OU A QUANTIDADE DE QUADROS NO EDITOR,
# O ESTADO SE AJUSTA SOZINHO.
func _duracao_da_anim(nome: String, plano_b: float) -> float:
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(nome):
		return plano_b
	var fps := anim.sprite_frames.get_animation_speed(nome)
	if fps <= 0.0:
		return plano_b
	var total := 0.0
	for i in anim.sprite_frames.get_frame_count(nome):
		total += anim.sprite_frames.get_frame_duration(nome, i) / fps
	return total if total > 0.0 else plano_b


# TOCA A ANIMAÇÃO SÓ SE ELA EXISTIR E SÓ SE JÁ NÃO FOR A ATUAL.
# SEM A SEGUNDA CHECAGEM, CHAMAR play() TODO FRAME REINICIARIA A ANIMAÇÃO
# NO PRIMEIRO QUADRO E ELA NUNCA ANDARIA.
func play(nome: String) -> void:
	if anim.sprite_frames == null:
		return
	if not anim.sprite_frames.has_animation(nome):
		return
	if anim.animation != nome:
		anim.play(nome)
