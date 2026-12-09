extends CharacterBody2D

enum PlayerState {
	idle,
	walk,
	jump,
	fall,
	attack,
	hurt,
	death
}

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
# OPCIONAL: Area2D COM O ALCANCE DO GOLPE, FILHA DO JOGADOR.
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
# OPCIONAL: Area2D MAIOR, PRA DETECTAR GATINHOS TONTOS POR PERTO.
# SEM ELA O ATAQUE FUNCIONA, MAS A CURA NÃO.
@onready var area_interacao: Area2D = get_node_or_null("AreaInteracao")
# A FORMA DE COLISÃO DO CORPO. É ELA QUE DIZ ONDE O GRIMALKIN ESTÁ DE VERDADE:
# NA CENA Player.tscn O DESENHO E A COLISÃO ESTÃO 15 PX À DIREITA DA ORIGEM
# DO NÓ, ENTÃO global_position NÃO É O CENTRO DO CORPO.
@onready var corpo: CollisionShape2D = get_node_or_null("CollisionShape2D")

const SPEED = 120
const JUMP_VELOCITY = -300
# O SEGUNDO PULO É MAIS FRACO DE PROPÓSITO: SE FOSSE IGUAL, O JOGADOR
# ALCANÇARIA O DOBRO DA ALTURA E TODO O LEVEL DESIGN PRECISARIA MUDAR.
const DOUBLE_JUMP_VELOCITY = -240
const MAX_JUMPS = 2

# 5 GOLPES ATÉ A TELA DE FIM DE JOGO. A HUD DESENHA UM SEGMENTO POR PONTO,
# ENTÃO MUDAR ESTE NÚMERO JÁ MUDA A BARRA.
const VIDA_MAXIMA = 5
const DANO_DO_GOLPE = 1

## QUANTO TEMPO SEGURANDO E PRA CURAR UM GATINHO.
## 3 SEGUNDOS PARADO NO MEIO DE DOIS ZUMBIS É IMPOSSÍVEL -- É ISSO QUE
## OBRIGA O JOGADOR A LIMPAR A ÁREA ANTES DE TENTAR CURAR.
const TEMPO_DE_CURA = 3.0

# USADOS SÓ SE A ANIMAÇÃO CORRESPONDENTE NÃO EXISTIR AINDA.
const ATTACK_FALLBACK = 0.30
const HURT_FALLBACK = 0.35
const DEATH_FALLBACK = 0.80
const ESPERA_APOS_MORTE = 0.5

# EMPURRÃO AO LEVAR DANO. O Y NEGATIVO TIRA O JOGADOR DO CHÃO UM POUCO:
# SEM ISSO O EMPURRÃO HORIZONTAL É ENGOLIDO PELO ATRITO E NÃO SE VÊ NADA.
const KNOCKBACK_X = 150.0
const KNOCKBACK_Y = -140.0
const TEMPO_INVULNERAVEL = 0.9

## QUANTOS PIXELS À FRENTE DO CORPO O GOLPE ALCANÇA.
## O DESLOCAMENTO FICA NO NÓ Hitbox (Area2D), NÃO NA FORMA FILHA DELE:
## É O Hitbox QUE O SCRIPT ESPELHA QUANDO O GRIMALKIN VIRA. COM A Hitbox
## NA POSIÇÃO 0, ESPELHAR NÃO MUDA NADA E O GOLPE SÓ ACERTA QUEM ESTÁ
## ENCOSTADO NO CORPO -- INCLUSIVE ATRÁS DELE.
@export var alcance_golpe: float = 12.0

@export_group("Fim de jogo")
## TELA MOSTRADA QUANDO A VIDA CHEGA A ZERO. DEIXE VAZIO PRA VOLTAR AO
## COMPORTAMENTO ANTIGO: RECARREGAR A FASE DIRETO, SEM TELA.
## preload E NÃO CAMINHO DIGITADO: SE O ARQUIVO SUMIR OU MUDAR DE NOME FORA
## DO GODOT, O ERRO APARECE NA HORA EM VEZ DE A TELA SIMPLESMENTE NÃO ABRIR.
@export var cena_game_over: PackedScene = preload("res://entidades/game_over.tscn")
## DESMARCADO: CAIR NO ABISMO REINICIA O TRECHO DIRETO, SEM A TELA. É O QUE O
## GDD DESCREVE ("O CONTATO ENCERRA A TENTATIVA ... SEM CUSTO DE VIDA").
## MARCADO: A QUEDA TAMBÉM MOSTRA A TELA DE FIM DE JOGO.
@export var game_over_na_queda: bool = false

@export_group("Habilidades")
## BOLHA CRIADA AO APERTAR K. preload PELO MESMO MOTIVO DA TELA DE FIM DE JOGO.
@export var cena_escudo: PackedScene = preload("res://entidades/escudo.tscn")
## SEGUNDOS QUE O AMULETO LEVA PRA RECARREGAR DEPOIS QUE A BOLHA SOME. A
## CONTAGEM COMEÇA NO FIM DA BOLHA, E NÃO NO APERTO DO K: CONTANDO DO APERTO,
## UMA BOLHA DE 4 s DEIXARIA SÓ 1 s DE ESPERA, E A RECARGA NÃO EXISTIRIA.
@export var recarga_escudo: float = 5.0

signal vida_mudou(atual: int, maximo: int)
signal morreu
## A HUD ESCUTA ISSO PRA DESENHAR A BARRINHA DE CURA. VAI DE 0.0 A 1.0.
signal progresso_cura(valor: float)
signal gatinho_curado
## A HUD ESCUTA ISSO PRA PISCAR O CONTADOR EM VERMELHO QUANDO A TECLA NÃO FAZ
## NADA: "salmao" (SEM LATA OU VIDA CHEIA) OU "escudo" (SEM CARGA OU JÁ ATIVO).
## SEM RETORNO NENHUM, O JOGADOR ACHARIA QUE A TECLA ESTÁ QUEBRADA.
signal acao_negada(qual: String)
signal comeu_salmao
signal escudo_ativado

var status: PlayerState
var jumps_left: int = MAX_JUMPS
var vida: int = VIDA_MAXIMA

var _tempo_estado: float = 0.0
var _duracao_estado: float = 0.0
var _invulneravel: float = 0.0
var _morto: bool = false
# EVITA RECARREGAR A CENA DUAS VEZES. O death_state CHAMA _reiniciar() A CADA
# PASSO DE FÍSICA DEPOIS DO TEMPO, E A TROCA DE CENA SÓ ACONTECE NO FIM DO QUADRO.
var _reiniciando: bool = false

var _alvo_cura: Node = null
var _segurando: float = 0.0

# A BOLHA ATIVA, OU null. ELA SE APAGA SOZINHA NO FIM, E is_instance_valid()
# DIZ SE AINDA EXISTE.
var _escudo: Node2D = null
# SEGUNDOS QUE FALTAM PRO AMULETO PODER SER USADO DE NOVO. 0 = PRONTO.
var _recarga: float = 0.0


func _ready() -> void:
	if hitbox:
		hitbox.monitoring = false
		hitbox.body_entered.connect(_ao_acertar)
		# COMEÇA OLHANDO PRA DIREITA, ENTÃO O GOLPE JÁ NASCE NA FRENTE.
		_virar_hitbox(1)

	go_to_idle_state()
	vida_mudou.emit(vida, VIDA_MAXIMA)


func _physics_process(delta: float) -> void:
	_invulneravel = maxf(_invulneravel - delta, 0.0)

	if not is_on_floor():
		velocity += get_gravity() * delta

	# RECARGA DOS PULOS. A CHECAGEM velocity.y >= 0 EVITA RECARREGAR NO
	# PRIMEIRO FRAME DO PULO, QUANDO is_on_floor() AINDA PODE SER true
	# PORQUE move_and_slide() DESTE FRAME AINDA NÃO RODOU.
	if is_on_floor() and velocity.y >= 0:
		jumps_left = MAX_JUMPS

	# AS DUAS HABILIDADES VALEM EM QUALQUER ESTADO, ATÉ NO AR E LEVANDO DANO:
	# É JUSTAMENTE NO MEIO DO APERTO QUE O JOGADOR PRECISA DELAS. FICAM AQUI,
	# E NÃO NO _process, PORQUE A CAIXA DE DIÁLOGO DESLIGA O _physics_process:
	# ASSIM AS TECLAS NÃO FUNCIONAM NO MEIO DE UMA CONVERSA.
	if not _morto:
		if Input.is_action_just_pressed("comer_salmao"):
			comer_salmao()
		if Input.is_action_just_pressed("escudo"):
			ativar_escudo()

	match status:
		PlayerState.idle:
			idle_state()
		PlayerState.walk:
			walk_state()
		PlayerState.jump:
			jump_state()
		PlayerState.fall:
			fall_state()
		PlayerState.attack:
			attack_state(delta)
		PlayerState.hurt:
			hurt_state(delta)
		PlayerState.death:
			death_state(delta)

	move_and_slide()


func _process(delta: float) -> void:
	_processar_cura(delta)
	# A RECARGA CORRE NO _process E NÃO NO _physics_process: A CAIXA DE DIÁLOGO
	# DESLIGA O _physics_process, E O AMULETO NÃO PODE FICAR PARADO DURANTE UMA
	# CONVERSA. NA PAUSA (ESC) O _process TAMBÉM PARA, E A RECARGA ESPERA JUNTO.
	if _recarga > 0.0:
		_recarga = maxf(_recarga - delta, 0.0)


# ──────────────────────────────────────────────── cura

func _processar_cura(delta: float) -> void:
	if _morto or not is_physics_processing() or status == PlayerState.hurt:
		_zerar_cura()
		return

	# PROCURA O ALVO TODO FRAME EM VEZ DE DEPENDER DO body_entered.
	# O SINAL SÓ DISPARA QUANDO O ZUMBI ENTRA NA ÁREA -- MAS ELE
	# NORMALMENTE JÁ ESTÁ DENTRO QUANDO CAI TONTO, PORQUE O JOGADOR
	# ACABOU DE BATER NELE DE PERTO.
	_alvo_cura = _achar_tonto_perto()

	if _alvo_cura == null:
		_zerar_cura()
		return

	if not Input.is_action_pressed("interagir"):
		_zerar_cura()
		return

	_segurando += delta
	progresso_cura.emit(clampf(_segurando / TEMPO_DE_CURA, 0.0, 1.0))

	if _segurando >= TEMPO_DE_CURA:
		_curar_alvo()


func _achar_tonto_perto() -> Node:
	if area_interacao == null:
		return null
	for c in area_interacao.get_overlapping_bodies():
		if c.has_method("esta_tonto") and c.esta_tonto():
			return c
	return null


func _curar_alvo() -> void:
	# SÓ GASTA A POÇÃO SE TIVER. SEM ISSO O JOGADOR SEGURARIA E POR TRÊS
	# SEGUNDOS COM ZERO POÇÕES E O GATINHO SUMIRIA DE GRAÇA.
	if not Estado.gastar_pocoes(Estado.CUSTO_CURA):
		_zerar_cura()
		# TODO: AVISO VISUAL DE "SEM POÇÕES"
		return

	_alvo_cura.curar()
	_alvo_cura = null
	_zerar_cura()
	gatinho_curado.emit()


func _zerar_cura() -> void:
	if _segurando > 0.0:
		progresso_cura.emit(0.0)
	_segurando = 0.0

# ──────────────────────────────────────────────── transições

func go_to_idle_state():
	status = PlayerState.idle
	play("idle")


func go_to_walk_state():
	status = PlayerState.walk
	play("walk")


func go_to_jump_state():
	status = PlayerState.jump
	play("jump")
	# USA = E NÃO += PARA O PULO DUPLO FUNCIONAR MESMO CAINDO RÁPIDO:
	# SE SOMASSE, A VELOCIDADE DE QUEDA ANULARIA O IMPULSO.
	jumps_left -= 1
	velocity.y = JUMP_VELOCITY if jumps_left == MAX_JUMPS - 1 else DOUBLE_JUMP_VELOCITY


func go_to_fall_state():
	status = PlayerState.fall
	play("fall")


func go_to_attack_state():
	status = PlayerState.attack
	play("attack")
	_tempo_estado = 0.0
	_duracao_estado = _duracao_da_anim("attack", ATTACK_FALLBACK)

	# NO CHÃO O GOLPE PRENDE O JOGADOR NO LUGAR: ATACAR TEM QUE CUSTAR
	# ALGUMA COISA. NO AR ELE MANTÉM O IMPULSO, SENÃO O PULO MORRE NO MEIO.
	if is_on_floor():
		velocity.x = 0.0

	if hitbox:
		hitbox.monitoring = true


func go_to_hurt_state(origem_x: float):
	status = PlayerState.hurt
	play("hurt")
	_tempo_estado = 0.0
	_duracao_estado = _duracao_da_anim("hurt", HURT_FALLBACK)
	_invulneravel = TEMPO_INVULNERAVEL

	# COMPARA COM O CENTRO DO CORPO, NÃO COM global_position. COM A ORIGEM
	# 15 PX À ESQUERDA DO DESENHO, UM ZUMBI ENCOSTANDO PELA ESQUERDA FICAVA
	# "À DIREITA" DA ORIGEM E O GRIMALKIN ERA EMPURRADO PRA CIMA DELE.
	var dir := 1.0 if centro_x() > origem_x else -1.0
	velocity.x = dir * KNOCKBACK_X
	velocity.y = KNOCKBACK_Y

	if hitbox:
		hitbox.monitoring = false


func go_to_death_state():
	status = PlayerState.death
	play("death")
	_tempo_estado = 0.0
	_duracao_estado = _duracao_da_anim("death", DEATH_FALLBACK)
	velocity.x = 0.0
	if hitbox:
		hitbox.monitoring = false


# ──────────────────────────────────────────────── estados

func idle_state():
	move()

	if not is_on_floor():
		# ANDOU PRA FORA DA BORDA SEM PULAR. PERDE O PULO DE CHÃO E FICA
		# SÓ COM O DO AR -- SENÃO DARIA PRA CAIR E PULAR DUAS VEZES.
		jumps_left = MAX_JUMPS - 1
		go_to_fall_state()
		return

	if Input.is_action_just_pressed("attack"):
		go_to_attack_state()
		return

	# O PULO VEM ANTES DA TROCA PRA walk. NA ORDEM INVERSA, APERTAR DIREÇÃO
	# E PULO NO MESMO QUADRO FAZIA O ESTADO VIRAR walk E SAIR COM return:
	# NO QUADRO SEGUINTE O "just_pressed" JÁ TINHA PASSADO E O PULO SUMIA.
	if Input.is_action_just_pressed("jump"):
		go_to_jump_state()
		return

	if velocity.x != 0:
		go_to_walk_state()
		return


func walk_state():
	move()

	if not is_on_floor():
		jumps_left = MAX_JUMPS - 1
		go_to_fall_state()
		return

	if Input.is_action_just_pressed("attack"):
		go_to_attack_state()
		return

	# MESMO MOTIVO DO idle_state: SOLTAR A DIREÇÃO E PULAR NO MESMO QUADRO
	# NÃO PODE ENGOLIR O PULO.
	if Input.is_action_just_pressed("jump"):
		go_to_jump_state()
		return

	if velocity.x == 0:
		go_to_idle_state()
		return


func jump_state():
	move()

	if Input.is_action_just_pressed("attack"):
		go_to_attack_state()
		return

	if Input.is_action_just_pressed("jump") and jumps_left > 0:
		go_to_jump_state()
		return

	if velocity.y >= 0:
		go_to_fall_state()
		return

	# BATEU A CABEÇA NO TETO: velocity.y FOI ZERADA PELA COLISÃO.
	if is_on_ceiling():
		go_to_fall_state()
		return


func fall_state():
	move()

	if Input.is_action_just_pressed("attack"):
		go_to_attack_state()
		return

	if Input.is_action_just_pressed("jump") and jumps_left > 0:
		go_to_jump_state()
		return

	if is_on_floor():
		if velocity.x == 0:
			go_to_idle_state()
		else:
			go_to_walk_state()
		return


func attack_state(delta: float):
	# NO AR O JOGADOR AINDA CONTROLA A DIREÇÃO; NO CHÃO FICA PRESO.
	if not is_on_floor():
		move()
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	_tempo_estado += delta
	if _tempo_estado >= _duracao_estado:
		if hitbox:
			hitbox.monitoring = false
		_voltar_ao_normal()


func hurt_state(delta: float):
	# SEM move(): DURANTE O DANO O JOGADOR NÃO TEM CONTROLE.
	# É O QUE FAZ O EMPURRÃO SER SENTIDO COMO PUNIÇÃO.
	_tempo_estado += delta
	if _tempo_estado >= _duracao_estado:
		_voltar_ao_normal()


func death_state(delta: float):
	velocity.x = move_toward(velocity.x, 0, SPEED)
	_tempo_estado += delta
	if _tempo_estado >= _duracao_estado + ESPERA_APOS_MORTE:
		_fim_da_vida()


func _voltar_ao_normal():
	if not is_on_floor():
		go_to_fall_state()
	elif velocity.x == 0:
		go_to_idle_state()
	else:
		go_to_walk_state()


# ──────────────────────────────────────────────── dano

func receber_dano(dano: int, origem_x: float = global_position.x) -> void:
	if _morto or _invulneravel > 0.0:
		return
	# A BOLHA NÃO TORNA O GRIMALKIN INVULNERÁVEL: ELA SÓ DESFAZ OS LASERS ANTES
	# QUE CHEGUEM NELE (escudo.gd E laser.gd). ZUMBI, DRONE, ESPINHO E O CHEFE
	# MACHUCAM COM OU SEM BOLHA.

	vida -= dano
	vida_mudou.emit(maxi(vida, 0), VIDA_MAXIMA)

	# TOMAR DANO CANCELA A CURA EM ANDAMENTO. SEM ISSO OS 3 SEGUNDOS NÃO
	# SIGNIFICARIAM NADA -- O JOGADOR SEGURARIA E LEVANDO PORRADA.
	_zerar_cura()

	if vida <= 0:
		_morrer()
		return

	go_to_hurt_state(origem_x)


func _morrer() -> void:
	if _morto:
		return
	_morto = true
	go_to_death_state()
	morreu.emit()


func matar() -> void:
	if _morto:
		return
	_morto = true
	vida = 0
	vida_mudou.emit(0, VIDA_MAXIMA)
	morreu.emit()
	if game_over_na_queda:
		call_deferred("_fim_da_vida")
	else:
		call_deferred("_reiniciar")


# ABRE A TELA DE FIM DE JOGO, OU RECARREGA DIRETO SE O CAMPO ESTIVER VAZIO.
# QUEM CUIDA DE RECARREGAR A FASE A PARTIR DAÍ É O game_over.gd.
func _fim_da_vida() -> void:
	if _reiniciando:
		return
	if cena_game_over == null:
		_reiniciar()
		return
	_reiniciando = true
	var tela := cena_game_over.instantiate()
	# FILHA DA CENA ATUAL E NÃO DO GRIMALKIN NEM DA RAIZ: QUANDO A FASE FOR
	# RECARREGADA, A TELA É APAGADA JUNTO COM ELA.
	get_tree().current_scene.add_child(tela)


# POR ENQUANTO SÓ RECARREGA A CENA. QUANDO A TOCHA EXISTIR, AQUI ENTRA
# O RESET DO SEGMENTO E O RESPAWN NO CHECKPOINT.
func _reiniciar() -> void:
	if _reiniciando:
		return
	_reiniciando = true
	Estado.resetar_trecho()
	get_tree().reload_current_scene()


func _ao_acertar(alvo: Node) -> void:
	if alvo == self:
		return
	if alvo.has_method("receber_dano"):
		# MANDA O CENTRO DO CORPO: É COM ELE QUE O ZUMBI DECIDE PRA QUAL LADO RECUAR.
		alvo.receber_dano(DANO_DO_GOLPE, centro_x())


# ──────────────────────────────────────────────── interface pública

# ──────────────────────────────────────────────── salmão e escudo

## TECLA I. DEVOLVE Estado.CURA_DA_LATA PONTOS DE VIDA.
## COM A VIDA CHEIA A LATA NÃO É GASTA: NUM JOGO COM SÓ TRÊS LATAS, PERDER
## UMA POR APERTAR A TECLA SEM QUERER SERIA PUNIÇÃO DEMAIS.
func comer_salmao() -> void:
	if vida >= VIDA_MAXIMA or not Estado.usar_lata():
		acao_negada.emit("salmao")
		return
	vida = mini(vida + Estado.CURA_DA_LATA, VIDA_MAXIMA)
	vida_mudou.emit(vida, VIDA_MAXIMA)
	comeu_salmao.emit()
	# CLARÃO VERDE RÁPIDO NO GRIMALKIN. É O AVISO DE QUE A CURA ENTROU,
	# NO LUGAR ONDE O JOGADOR ESTÁ OLHANDO.
	var t := create_tween()
	anim.modulate = Color(0.6, 1.6, 0.8)
	t.tween_property(anim, "modulate", Color.WHITE, 0.35)


## TECLA K. CRIA A BOLHA EM VOLTA DO GRIMALKIN.
## COM UMA BOLHA JÁ ATIVA, OU COM O AMULETO RECARREGANDO, A TECLA NÃO FAZ NADA
## (A HUD PISCA O CONTADOR EM VERMELHO). A CARGA SÓ É GASTA QUANDO A BOLHA
## REALMENTE APARECE.
func ativar_escudo() -> void:
	if protegido() or _recarga > 0.0 or cena_escudo == null or not Estado.gastar_escudo():
		acao_negada.emit("escudo")
		return
	_escudo = cena_escudo.instantiate()
	_escudo.alvo = self
	# QUANDO A BOLHA SAI DA ÁRVORE (FIM DO TEMPO), A RECARGA COMEÇA.
	_escudo.tree_exiting.connect(_ao_escudo_acabar)
	# FILHA DA CENA E NÃO DO GRIMALKIN: COMO FILHA DELE, A BOLHA VIRARIA JUNTO
	# COM O flip E HERDARIA O DESLOCAMENTO DE 15 PX DA ORIGEM. ELA MESMA SEGUE
	# O CENTRO DO CORPO A CADA QUADRO.
	get_tree().current_scene.add_child(_escudo)
	escudo_ativado.emit()


func _ao_escudo_acabar() -> void:
	_escudo = null
	_recarga = recarga_escudo


## true ENQUANTO A BOLHA EXISTE.
func protegido() -> bool:
	return _escudo != null and is_instance_valid(_escudo)


## QUANTO DO AMULETO JÁ RECARREGOU, DE 0.0 (A BOLHA ACABOU DE SUMIR) A 1.0
## (PRONTO). A HUD USA ISTO PRA ENCHER O ÍCONE DE BAIXO PRA CIMA.
func carga_do_amuleto() -> float:
	if recarga_escudo <= 0.0:
		return 1.0
	return 1.0 - _recarga / recarga_escudo


## FRAÇÃO DO TEMPO QUE A BOLHA ATIVA AINDA TEM, DE 1.0 A 0.0. SEM BOLHA, 0.0.
func tempo_da_bolha() -> float:
	if not protegido() or not _escudo.has_method("restante"):
		return 0.0
	return _escudo.restante() / maxf(_escudo.duracao, 0.001)


## CENTRO DO CORPO NO MUNDO (X E Y). A BOLHA E OS ROBÔS USAM ISTO.
func centro() -> Vector2:
	if corpo:
		return corpo.global_position
	return global_position


## X DO CENTRO DO CORPO NO MUNDO. USE ISTO, E NÃO global_position.x,
## SEMPRE QUE PRECISAR SABER DE QUE LADO ALGO ESTÁ EM RELAÇÃO AO GRIMALKIN.
func centro_x() -> float:
	if corpo:
		return corpo.global_position.x
	return global_position.x


## CHAMADO PELA CAIXA DE DIÁLOGO. PARAR SÓ O _physics_process DEIXAVA A
## ANIMAÇÃO ANTERIOR RODANDO: QUEM APERTAVA E ANDANDO FICAVA ANDANDO NO
## LUGAR A CONVERSA INTEIRA. O GOLPE TAMBÉM É DESLIGADO, SENÃO UMA Hitbox
## LIGADA NO MEIO DO ATAQUE CONTINUARIA ACERTANDO DEPOIS DA CONVERSA.
func congelar(sim: bool) -> void:
	set_physics_process(not sim)
	if not sim:
		return
	velocity = Vector2.ZERO
	if hitbox:
		hitbox.monitoring = false
	if not _morto:
		go_to_idle_state()


# ──────────────────────────────────────────────── auxiliares

func move():
	var direction := Input.get_axis("left", "right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	if direction < 0:
		anim.flip_h = true
		_virar_hitbox(-1)
	elif direction > 0:
		anim.flip_h = false
		_virar_hitbox(1)


func _virar_hitbox(dir: int) -> void:
	if hitbox:
		hitbox.position.x = alcance_golpe * dir


# LÊ A DURAÇÃO REAL DA ANIMAÇÃO EM VEZ DE CHUTAR UM NÚMERO.
func _duracao_da_anim(nome: String, plano_b: float) -> float:
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(nome):
		return plano_b
	var fps := anim.sprite_frames.get_animation_speed(nome)
	if fps <= 0.0:
		return plano_b
	var total := 0.0
	for i in anim.sprite_frames.get_frame_count(nome):
		total += anim.sprite_frames.get_frame_duration(nome, i) / fps
	# O AnimatedSprite2D DO GRIMALKIN TEM Speed Scale 1.5. SEM ESTA DIVISÃO
	# O ESTADO DURAVA 1,5 VEZ A ANIMAÇÃO, E A ANIMAÇÃO RECOMEÇAVA ANTES DO
	# ESTADO ACABAR (O GOLPE "DUPLO", A MORTE QUE LEVANTA E MORRE DE NOVO).
	if absf(anim.speed_scale) > 0.0:
		total /= absf(anim.speed_scale)
	return total if total > 0.0 else plano_b


# TOCA A ANIMAÇÃO SÓ SE ELA EXISTIR E SÓ SE JÁ NÃO FOR A ATUAL.
func play(nome: String) -> void:
	if anim.sprite_frames == null:
		return
	if not anim.sprite_frames.has_animation(nome):
		return
	if anim.animation != nome:
		anim.play(nome)
