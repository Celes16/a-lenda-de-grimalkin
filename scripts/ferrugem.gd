extends CharacterBody2D
# FERRUGEM: CHEFE DO SALÃO DO TRONO. MELHOR AMIGO DO VERMIS E A PRIMEIRA
# COBAIA DO SORO. O BRAÇO DA FRENTE É DE FERRO E LANÇA UMA GARRA PRESA NUMA
# CORRENTE.
#
# ATAQUES (CADA UM AVISA ANTES, PRA SER DESVIÁVEL):
#   SOCO        -> PERTO DO GRIMALKIN. O BRAÇO VAI PRA TRÁS E BRILHA (0,35 s),
#                  E ELE AVANÇA DANDO UM SOCO. PULAR OU RECUAR ESCAPA.
#   ARPÃO       -> DE LONGE. UM "!" EM CIMA DA CABEÇA E A GARRA ERGUIDA
#                  (0,6 s), E ELA SAI RETA NA ALTURA DO PEITO. SE PEGAR, PUXA
#                  O GRIMALKIN ATÉ ELE ("VEM CÁ!") E TERMINA COM UM GANCHO QUE
#                  JOGA ELE PRO ALTO. PULAR POR CIMA DA GARRA ESCAPA. NÃO É
#                  LASER: A BOLHA DO ESCUDO NÃO SEGURA.
#   MINI ROBÔS  -> ERGUE A PATA E ASSOBIA: CAEM MINI ROBÔS DAS ESCOTILHAS DO
#                  TETO, QUE ATIRAM LASERS (ESSES A BOLHA SEGURA). UM GOLPE
#                  DESTRÓI CADA ROBÔ.
# COM METADE DA VIDA ELE FICA MAIS RÁPIDO, USA O ARPÃO MAIS VEZES E CHAMA
# TRÊS ROBÔS EM VEZ DE DOIS.
#
# NÃO MACHUCA SÓ POR ENCOSTAR: COMO O GRIMALKIN SÓ BATE DE PERTO, DANO POR
# CONTATO DEIXARIA A LUTA INJUSTA. OS GOLPES DO GRIMALKIN NÃO INTERROMPEM UM
# ATAQUE JÁ COMEÇADO (O BRAÇO DE FERRO NÃO PARA); FORA DOS ATAQUES, TRÊS
# GOLPES SEGUIDOS FAZEM ELE SALTAR PRA TRÁS, PRA NINGUÉM PRENDER ELE NA PAREDE.
#
# QUEM COMEÇA A LUTA É A CENA (arena_ferrugem.gd), CHAMANDO comecar().
#
# CENA:
#   Ferrugem (CharacterBody2D)  <- camada 3 (inimigos), máscara 1 (chão)
#   ├── AnimatedSprite2D        <- montado pelo script, sprites/castelo/ferrugem.png
#   ├── CollisionShape2D
#   ├── Golpe (Area2D)          <- máscara 2: o soco e o gancho
#   ├── Mao (Marker2D)          <- de onde a garra sai (lado direito)
#   └── Aviso (Label)           <- o "!" do arpão

enum Fase { espera, rugindo, andando, prep_soco, socando, prep_arpao, arpao, puxando,
	gancho, chamando, recuando, recuperando, derrotado }

signal vida_mudou(atual: int, maximo: int)
signal derrotado
## TEXTO CURTO PRA HUD DA LUTA MOSTRAR GRANDE ("VEM CÁ!").
signal grito(texto: String)

@export_group("Vida")
@export var vida_maxima: int = 24

@export_group("Movimento")
@export var velocidade: float = 46.0
## DISTÂNCIA EM QUE ELE PREFERE O SOCO.
@export var alcance_soco: float = 46.0
## DE LONGE (ACIMA DISTO) ELE PREFERE O ARPÃO.
@export var distancia_arpao: float = 90.0
## LIMITES DO SALÃO, PRA O SALTO PRA TRÁS NÃO JOGAR ELE PRA FORA.
@export var arena_min_x: float = 24.0
@export var arena_max_x: float = 296.0

@export_group("Ataques")
@export var dano: int = 1
@export var cena_garra: PackedScene
@export var cena_mini_robo: PackedScene
## SEGUNDOS ENTRE DOIS CHAMADOS DE ROBÔS.
@export var intervalo_robos: float = 10.0
## NO MÁXIMO ESTES ROBÔS VIVOS AO MESMO TEMPO.
@export var maximo_robos: int = 3

const Q := 48
const ANIMACOES := [
	# NOME, LINHA, QUADROS, QPS, REPETE
	["parado", 0, 4, 5.0, true],
	["andar", 1, 4, 7.0, true],
	["soco", 2, 4, 10.0, false],
	["arpao", 3, 4, 8.0, false],
	["chamar", 4, 3, 5.0, false],
	["hurt", 5, 2, 10.0, false],
	["derrotado", 6, 3, 4.0, false],
	["rugido", 7, 2, 6.0, true],
]
const TEMPO_PREP_SOCO := 0.35
const TEMPO_SOCO := 0.28
const VELOCIDADE_SOCO := 190.0
const TEMPO_PREP_ARPAO := 0.6
const VELOCIDADE_PUXAO := 240.0
const TEMPO_CHAMANDO := 0.9
const TEMPO_RECUPERANDO := 0.45
const GOLPES_PRA_RECUAR := 3
const JANELA_GOLPES := 1.2
const FLASH := 0.08

var fase: Fase = Fase.espera
var vida: int
var direcao: int = -1

var _t: float = 0.0
var _jogador: Node2D = null
var _espera_arpao: float = 2.0
var _espera_robos: float = 5.0
var _golpes_seguidos: int = 0
var _t_golpes: float = 0.0
var _flash: float = 0.0
var _garra: Node2D = null
var _ja_acertou_soco: bool = false
var _furioso: bool = false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var golpe: Area2D = $Golpe
@onready var mao: Marker2D = $Mao
@onready var aviso: Label = $Aviso
@onready var forma: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("chefe")
	vida = vida_maxima
	anim.sprite_frames = montar_quadros(load("res://sprites/castelo/ferrugem.png"))
	aviso.visible = false
	golpe.monitoring = false
	_atualizar_lado()
	_tocar(&"parado")


## TAMBÉM É USADA PELA CENA PRA MONTAR A PRÉVIA E O RETRATO.
static func montar_quadros(folha: Texture2D) -> SpriteFrames:
	var quadros := SpriteFrames.new()
	quadros.remove_animation(&"default")
	for a in ANIMACOES:
		var nome: StringName = a[0]
		quadros.add_animation(nome)
		quadros.set_animation_speed(nome, a[3])
		quadros.set_animation_loop(nome, a[4])
		for i in a[2]:
			var t := AtlasTexture.new()
			t.atlas = folha
			t.region = Rect2(i * Q, a[1] * Q, Q, Q)
			quadros.add_frame(nome, t)
	return quadros


## RETRATO PRA CAIXA DE DIÁLOGO: A CABEÇA DO PRIMEIRO QUADRO.
static func retrato() -> Texture2D:
	var t := AtlasTexture.new()
	t.atlas = load("res://sprites/castelo/ferrugem.png")
	t.region = Rect2(14, 0, 30, 30)
	return t


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_t += delta
	_t_golpes += delta
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			anim.modulate = _cor_normal()

	if fase not in [Fase.espera, Fase.derrotado, Fase.rugindo]:
		_espera_arpao -= delta
		_espera_robos -= delta

	match fase:
		Fase.espera, Fase.derrotado:
			velocity.x = 0.0
		Fase.rugindo:
			velocity.x = 0.0
			if _t >= 0.9:
				aviso.visible = false
				_ir(Fase.andando)
		Fase.andando:
			_andando()
		Fase.prep_soco:
			velocity.x = 0.0
			if _t >= TEMPO_PREP_SOCO:
				_ir(Fase.socando)
				_ja_acertou_soco = false
				golpe.monitoring = true
				_tocar(&"soco")
				anim.frame = 1
		Fase.socando:
			velocity.x = direcao * VELOCIDADE_SOCO * _ritmo()
			_checar_golpe()
			if _t >= TEMPO_SOCO:
				golpe.set_deferred("monitoring", false)
				_ir(Fase.recuperando)
		Fase.prep_arpao:
			velocity.x = 0.0
			aviso.visible = int(_t * 12.0) % 2 == 0
			if _t >= TEMPO_PREP_ARPAO / _ritmo():
				aviso.visible = false
				_lancar_garra()
		Fase.arpao:
			velocity.x = 0.0
			# A GARRA VOLTOU SEM PEGAR NADA.
			if _garra == null or not is_instance_valid(_garra):
				_ir(Fase.recuperando)
		Fase.puxando:
			velocity.x = 0.0
			_puxar(delta)
		Fase.gancho:
			velocity.x = 0.0
			if _t >= 0.35:
				_ir(Fase.recuperando)
		Fase.chamando:
			velocity.x = 0.0
			if _t >= TEMPO_CHAMANDO:
				_ir(Fase.recuperando)
		Fase.recuando:
			if is_on_floor() and _t > 0.2:
				_ir(Fase.recuperando)
		Fase.recuperando:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _t >= TEMPO_RECUPERANDO / _ritmo():
				_ir(Fase.andando)
				_tocar(&"andar")

	move_and_slide()
	# NUNCA SAI DO SALÃO, NEM NO EMBALO DO SOCO.
	global_position.x = clampf(global_position.x, arena_min_x, arena_max_x)


# ──────────────────────────────────────────────── decisões

func _andando() -> void:
	var p := _alvo()
	if p == null:
		velocity.x = 0.0
		return
	var dx: float = _x_do(p) - global_position.x
	_encarar(signf(dx) if dx != 0.0 else float(direcao))
	var dist := absf(dx)

	# PRIMEIRO OS ROBÔS, SE DER: É O ATAQUE MAIS RARO.
	if _espera_robos <= 0.0 and _robos_vivos() < maximo_robos and cena_mini_robo:
		_chamar_robos()
		return
	if dist <= alcance_soco:
		_ir(Fase.prep_soco)
		velocity.x = 0.0
		_tocar(&"soco")
		anim.frame = 0
		anim.pause()
		return
	if dist >= distancia_arpao and _espera_arpao <= 0.0 and cena_garra:
		_ir(Fase.prep_arpao)
		velocity.x = 0.0
		_tocar(&"arpao")
		anim.frame = 0
		anim.pause()
		return
	velocity.x = direcao * velocidade * _ritmo()
	_tocar(&"andar")


func _lancar_garra() -> void:
	_ir(Fase.arpao)
	anim.play(&"arpao")
	anim.frame = 1
	anim.pause()
	_garra = cena_garra.instantiate()
	_garra.dono = self
	_garra.direcao = direcao
	get_parent().add_child(_garra)
	_garra.global_position = mao.global_position
	_espera_arpao = (2.6 if _furioso else 4.0)


## CHAMADO PELA GARRA QUANDO ELA ACERTA O GRIMALKIN.
func garra_acertou(p: Node2D) -> void:
	if fase != Fase.arpao:
		return
	_ir(Fase.puxando)
	grito.emit("VEM CÁ!")
	if p.has_method("congelar"):
		p.congelar(true)


# ARRASTA O GRIMALKIN NA HORIZONTAL ATÉ FICAR NA FRENTE DO FERRUGEM. O _physics_process
# DELE ESTÁ DESLIGADO (congelar), ENTÃO MEXER NA POSIÇÃO NÃO BRIGA COM A FÍSICA.
func _puxar(delta: float) -> void:
	var p := _alvo()
	if p == null:
		_soltar_garra()
		_ir(Fase.recuperando)
		return
	var destino_x := global_position.x + direcao * 26.0
	var px := _x_do(p)
	var passo := VELOCIDADE_PUXAO * delta
	var novo := move_toward(px, destino_x, passo)
	p.global_position.x += novo - px
	if _garra and is_instance_valid(_garra):
		_garra.global_position.x = _x_do(p)
	if absf(novo - destino_x) < 1.0 or _t > 2.0:
		_dar_gancho(p)


func _dar_gancho(p: Node2D) -> void:
	_soltar_garra()
	_ir(Fase.gancho)
	_tocar(&"soco")
	anim.frame = 2
	if p.has_method("congelar"):
		p.congelar(false)
	if p.has_method("receber_dano"):
		p.receber_dano(dano, global_position.x)
	# O GANCHO JOGA PRO ALTO, ALÉM DO EMPURRÃO NORMAL DO DANO.
	if "velocity" in p:
		p.velocity.y = -260.0


func _soltar_garra() -> void:
	if _garra and is_instance_valid(_garra):
		_garra.queue_free()
	_garra = null


func _chamar_robos() -> void:
	_ir(Fase.chamando)
	_tocar(&"chamar")
	_espera_robos = intervalo_robos * (0.7 if _furioso else 1.0)
	var escotilhas := get_tree().get_nodes_in_group("escotilha")
	escotilhas.shuffle()
	var qtd := mini(3 if _furioso else 2, maximo_robos - _robos_vivos())
	for i in mini(qtd, escotilhas.size()):
		var r = cena_mini_robo.instantiate()
		get_parent().add_child(r)
		r.global_position = escotilhas[i].global_position + Vector2(0, 8)


func _robos_vivos() -> int:
	var n := 0
	for r in get_tree().get_nodes_in_group("mini_robo"):
		if r.has_method("esta_quebrado") and not r.esta_quebrado():
			n += 1
	return n


func _checar_golpe() -> void:
	if _ja_acertou_soco:
		return
	for c in golpe.get_overlapping_bodies():
		if c.is_in_group("Player") and c.has_method("receber_dano"):
			_ja_acertou_soco = true
			c.receber_dano(dano, global_position.x)


# ──────────────────────────────────────────────── interface pública

## A CENA CHAMA ISTO QUANDO A LUTA COMEÇA. rugir: A ENTRADA CURTA DA SEGUNDA
## TENTATIVA ("ELE TE VÊ E ATACA DE NOVO").
func comecar(rugir: bool = false) -> void:
	_espera_arpao = 2.0
	_espera_robos = 5.0
	if rugir:
		_ir(Fase.rugindo)
		_tocar(&"rugido")
		aviso.text = "!"
		aviso.visible = true
	else:
		_ir(Fase.andando)


## GOLPE DO GRIMALKIN.
func receber_dano(qtd: int, origem_x: float = INF) -> void:
	if fase in [Fase.espera, Fase.derrotado, Fase.rugindo]:
		return
	vida = maxi(vida - qtd, 0)
	vida_mudou.emit(vida, vida_maxima)
	anim.modulate = Color(2.2, 2.2, 2.2)
	_flash = FLASH
	if not _furioso and vida <= vida_maxima / 2:
		_furioso = true
		grito.emit("FERRUGEM PERDE A PACIÊNCIA")
	if vida <= 0:
		_derrotar()
		return
	if _t_golpes > JANELA_GOLPES:
		_golpes_seguidos = 0
	_golpes_seguidos += 1
	_t_golpes = 0.0
	# SÓ FORA DE UM ATAQUE O GOLPE FAZ EFEITO NA POSE.
	if fase in [Fase.andando, Fase.recuperando]:
		if _golpes_seguidos >= GOLPES_PRA_RECUAR:
			_golpes_seguidos = 0
			_recuar(origem_x)
		else:
			_tocar(&"hurt")
			_ir(Fase.recuperando)


func esta_derrotado() -> bool:
	return fase == Fase.derrotado


## PRA ARENA: DEIXA O FERRUGEM AJOELHADO SEM PASSAR PELA LUTA (QUANDO ELE JÁ
## FOI POUPADO E A CENA É RECARREGADA).
func ficar_derrotado() -> void:
	vida = 0
	_ir(Fase.derrotado)
	anim.play(&"derrotado")
	anim.frame = 2
	anim.pause()


# ──────────────────────────────────────────────── auxiliares

func _recuar(origem_x: float) -> void:
	_ir(Fase.recuando)
	var lado := 1.0 if is_inf(origem_x) or global_position.x >= origem_x else -1.0
	# PERTO DA PAREDE, SALTA PRO OUTRO LADO, POR CIMA DO GRIMALKIN.
	if (lado > 0 and global_position.x > arena_max_x - 50) or (lado < 0 and global_position.x < arena_min_x + 50):
		lado = -lado
		velocity = Vector2(lado * 190.0, -300.0)
	else:
		velocity = Vector2(lado * 160.0, -220.0)
	_tocar(&"hurt")


func _derrotar() -> void:
	_soltar_garra()
	golpe.set_deferred("monitoring", false)
	aviso.visible = false
	var p := _alvo()
	if p and p.has_method("congelar") and fase == Fase.puxando:
		p.congelar(false)
	_ir(Fase.derrotado)
	velocity = Vector2.ZERO
	anim.modulate = _cor_normal()
	anim.play(&"derrotado")
	derrotado.emit()


# TROCA DE FASE. A ANIMAÇÃO DE CADA FASE É ESCOLHIDA POR QUEM CHAMA.
func _ir(f: Fase) -> void:
	fase = f
	_t = 0.0


func _ritmo() -> float:
	return 1.3 if _furioso else 1.0


func _cor_normal() -> Color:
	# FURIOSO, O PELO FICA UM POUCO MAIS AVERMELHADO.
	return Color(1.15, 0.9, 0.85) if _furioso else Color.WHITE


func _alvo() -> Node2D:
	if _jogador == null or not is_instance_valid(_jogador):
		var j := get_tree().get_nodes_in_group("Player")
		_jogador = j[0] if not j.is_empty() else null
	return _jogador


func _x_do(p: Node2D) -> float:
	return p.centro_x() if p.has_method("centro_x") else p.global_position.x


func _encarar(dir: float) -> void:
	var d := 1 if dir > 0 else -1
	if d != direcao:
		direcao = d
		_atualizar_lado()


func _atualizar_lado() -> void:
	anim.flip_h = direcao < 0
	mao.position.x = absf(mao.position.x) * direcao
	golpe.position.x = absf(golpe.position.x) * direcao


func _tocar(nome: StringName) -> void:
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(nome):
		return
	if anim.animation != nome or not anim.is_playing():
		anim.play(nome)
