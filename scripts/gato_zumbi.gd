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
## NA FLORESTA: floresta_gato_01 ... floresta_gato_05
## SE FICAR VAZIO, VIRA "nome_da_cena/NomeDoNó" (EX.: "floresta/GatoZumbi3").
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
@export var vida_maxima: int = 5
@export var dano: int = 1
## JANELA EM QUE A CURA É POSSÍVEL. DEPOIS DISSO ELE SE LEVANTA.
@export var tempo_tonto: float = 10.0
@export var grupo_do_jogador: String = "Player"

@export_group("Ao ser curado")
## CENA gato_salvo.tscn -- ele sai andando em direção ao portal.
@export var cena_gato_salvo: PackedScene

# USADO SÓ SE A ANIMAÇÃO hurt NÃO EXISTIR. SEM O PLANO B O ESTADO TRAVA.
const HURT_FALLBACK = 0.25
# DISTÂNCIA, EM PIXELS, QUE ELE RECUA AO LEVAR GOLPE. DÁ PESO AO ATAQUE E
# AFASTA O ZUMBI DO GRIMALKIN.
const RECUO = 16.0
# FREIO DO RECUO, EM PIXELS POR SEGUNDO AO QUADRADO. MULTIPLICADO POR delta,
# O FREIO NÃO DEPENDE DO FPS. A VERSÃO ANTERIOR TIRAVA 90 DE VELOCIDADE POR
# QUADRO E ZERAVA O RECUO NO PRIMEIRO QUADRO -- ELE ANDAVA MENOS DE 2 PX.
const FREIO_RECUO = 400.0
# PERSEGUINDO, ABAIXO DESTA DISTÂNCIA HORIZONTAL ELE PARA EM VEZ DE ESCOLHER
# UM LADO. EVITA A DIREÇÃO VIRAR 0 QUANDO O GRIMALKIN ESTÁ BEM EM CIMA DELE.
const ZONA_MORTA = 4.0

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


func _enter_tree() -> void:
	# GRUPO "zumbi" NO _enter_tree E NÃO NO _ready: O PORTAL CONTA OS ZUMBIS
	# NO _ready DELE, E ELE VEM ANTES DOS ZUMBIS NA ÁRVORE. O GODOT CHAMA O
	# _enter_tree DE TODA A CENA ANTES DE QUALQUER _ready, ENTÃO A CONTAGEM
	# JÁ ENXERGA TODOS. O gato_salvo TAMBÉM USA ESTE GRUPO PRA SE ASSUSTAR.
	add_to_group("zumbi")


func _ready() -> void:
	if id == "":
		id = _id_automatico()
	_origem_x = global_position.x
	vida = vida_maxima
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
	_dano_por_contato()


# ──────────────────────────────────────────────── transições

func go_to_walk_state():
	status = ZumbiState.walk
	play("walk")


func go_to_hurt_state(origem_x: float):
	status = ZumbiState.hurt
	play("hurt")
	_tempo_estado = 0.0
	_duracao_estado = _duracao_da_anim("hurt", HURT_FALLBACK)
	# RECUA PRA LONGE DE QUEM BATEU, NÃO PRA TRÁS DE ONDE ELE OLHA. GOLPE
	# PELAS COSTAS EMPURRAVA O ZUMBI NA DIREÇÃO DO GRIMALKIN.
	var dir := -float(direcao)
	if not is_inf(origem_x):
		dir = 1.0 if global_position.x >= origem_x else -1.0
	# VELOCIDADE INICIAL QUE, COM O FREIO CONSTANTE, PERCORRE EXATAMENTE
	# RECUO PIXELS ATÉ PARAR (v² = 2·a·d).
	velocity.x = dir * sqrt(2.0 * FREIO_RECUO * RECUO)


func go_to_tonto_state():
	status = ZumbiState.tonto
	play("tonto")
	_tempo_estado = 0.0
	velocity.x = 0.0
	ficou_tonto.emit()


# ──────────────────────────────────────────────── estados

func walk_state():
	# PERSEGUIR E PATRULHAR COMPARTILHAM O ESTADO PORQUE USAM A MESMA
	# ANIMAÇÃO. SÓ MUDA QUEM DECIDE A DIREÇÃO E A VELOCIDADE.
	if persegue and _ve_jogador():
		var dx := _x_do_jogador() - global_position.x
		# signi(int(dx)) DAVA 0 COM O JOGADOR A MENOS DE 1 PX NA HORIZONTAL.
		# COM direcao = 0, virar() FAZ 0 * -1 = 0 E O ZUMBI CONGELAVA PRA
		# SEMPRE, MESMO DEPOIS DE PERDER O JOGADOR DE VISTA.
		if absf(dx) <= ZONA_MORTA:
			velocity.x = 0.0
			return
		direcao = 1 if dx > 0.0 else -1
		_atualizar_flip()
		velocity.x = direcao * velocidade * 1.4   # CORRE MAIS QUE PATRULHA
		return

	velocity.x = direcao * velocidade

	# SÓ VIRA SE ESTIVER INDO PRA FORA DO TERRITÓRIO. SEM A CHECAGEM DE
	# DIREÇÃO, ELE VIRA TODO FRAME ENQUANTO ESTIVER ALÉM DO RAIO --
	# UM PASSO NÃO BASTA PRA VOLTAR PRA DENTRO, E ELE TREME NO LUGAR.
	var deslocamento := global_position.x - _origem_x
	var lado := 1 if deslocamento > 0.0 else -1
	if absf(deslocamento) > raio_patrulha and lado == direcao:
		virar()
	elif is_on_wall():
		virar()


func hurt_state(delta: float):
	velocity.x = move_toward(velocity.x, 0.0, FREIO_RECUO * delta)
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


## origem_x É O X DE QUEM BATEU. SEM ELE (INF), RECUA PRA TRÁS DE ONDE OLHA.
func receber_dano(qtd: int, origem_x: float = INF) -> void:
	if status == ZumbiState.tonto:
		return   # JÁ ESTÁ CAÍDO, NÃO HÁ O QUE BATER

	vida -= qtd
	if vida <= 0:
		go_to_tonto_state()
	else:
		go_to_hurt_state(origem_x)


## CHAMADO PELO GRIMALKIN DEPOIS DE SEGURAR E POR 3 SEGUNDOS.
func curar() -> void:
	if status != ZumbiState.tonto:
		return

	# INSTANCIA O GATINHO CURADO NA MESMA POSIÇÃO, JÁ COM A PALETA QUENTE.
	# O PAI É A CENA, NÃO ESTE NÓ -- SENÃO ELE SERIA APAGADO JUNTO NO
	# queue_free() LOGO ABAIXO.
	if cena_gato_salvo:
		var g := cena_gato_salvo.instantiate()
		# O PERSONAGEM É DECIDIDO AGORA, ANTES DO add_child: O _ready DO
		# GATO CURADO JÁ PRECISA DELE PRA MONTAR AS ANIMAÇÕES DESTE PERSONAGEM.
		var personagem := FalasFogueira.para_zumbi(id, get_tree())
		if "id" in g:
			# O ID QUE VIAJA ATÉ A FOGUEIRA É O DO PERSONAGEM. ASSIM O GATO QUE
			# APARECE LÁ É O MESMO QUE O JOGADOR VIU SER CURADO, MESMO COM O
			# ID AUTOMÁTICO DO ZUMBI ("floresta/GatoZumbi3").
			g.id = personagem.get("id", id)
		if "personagem" in g:
			g.personagem = personagem
		get_parent().add_child(g)
		g.global_position = global_position

	foi_curado.emit(id)
	queue_free()


# ──────────────────────────────────────────────── auxiliares

# DANO CHECADO TODO PASSO DE FÍSICA, COMO NOS ESPINHOS, EM VEZ DE body_entered.
# O SINAL SÓ DISPARA NA ENTRADA: QUEM CONTINUASSE ENCOSTADO DEPOIS DA
# INVULNERABILIDADE NÃO LEVAVA DANO NENHUM. A INVULNERABILIDADE DE 0,9 s DO
# GRIMALKIN É O QUE IMPEDE ISSO DE TIRAR VIDA TODO QUADRO.
# TAMBÉM NÃO HÁ MAIS monitoring LIGANDO E DESLIGANDO: O ESTADO tonto JÁ
# BASTA PRA NÃO MACHUCAR QUEM VEM CURAR.
func _dano_por_contato() -> void:
	if hitbox == null or status == ZumbiState.tonto:
		return
	for c in hitbox.get_overlapping_bodies():
		if c.is_in_group(grupo_do_jogador) and c.has_method("receber_dano"):
			c.receber_dano(dano, global_position.x)


func _ve_jogador() -> bool:
	var alvos := get_tree().get_nodes_in_group(grupo_do_jogador)
	if alvos.is_empty():
		return false

	var p: Node2D = alvos[0]
	if global_position.distance_to(p.global_position) > alcance_visao:
		return false

	_jogador = p
	return true


# PERSEGUE O CENTRO DO CORPO DO GRIMALKIN, NÃO A ORIGEM DO NÓ DELE.
func _x_do_jogador() -> float:
	if _jogador.has_method("centro_x"):
		return _jogador.centro_x()
	return _jogador.global_position.x


func virar() -> void:
	direcao *= -1
	_atualizar_flip()


func _atualizar_flip() -> void:
	anim.flip_h = direcao < 0
	# A ÁREA DE DANO ACOMPANHA O LADO PRA ONDE ELE OLHA.
	if hitbox:
		hitbox.position.x = absf(hitbox.position.x) * direcao


# NOME DA CENA + NOME DO NÓ. O GODOT NÃO DEIXA DOIS IRMÃOS COM O MESMO NOME,
# ENTÃO ISSO É ÚNICO DENTRO DA CENA. RENOMEAR O NÓ MUDA O ID.
func _id_automatico() -> String:
	var cena := ""
	if owner and owner.scene_file_path != "":
		cena = owner.scene_file_path.get_file().get_basename()
	return "%s/%s" % [cena, name]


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
	if absf(anim.speed_scale) > 0.0:
		total /= absf(anim.speed_scale)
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
