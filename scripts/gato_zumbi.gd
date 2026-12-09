extends CharacterBody2D

# GATO CONTROLADO PELO SORO DO VERMIS.
#
# ESTADOS: walk (ANDA, PATRULHA OU PERSEGUE), hurt (APANHOU), tonto (CAÍDO,
# ESPERANDO A CURA) E repelido (EMPURRADO PELA BOLHA DO ESCUDO).
#
# A MESMA CENA SERVE PROS DOIS COMPORTAMENTOS -- MARQUE "persegue" NO
# INSPETOR PRA ELE IR ATRÁS DO GRIMALKIN QUANDO O VÊ.
#
# NAVEGAÇÃO: ANTES DE CADA PASSO ELE TESTA O CAMINHO À FRENTE (test_move).
#   - DEGRAU DE ATÉ UM TILE: SOBE PULANDO, COMO O GATINHO CURADO;
#   - PAREDE MAIS ALTA OU BEIRADA FUNDA: PATRULHANDO, VIRA E PASSA A
#     PATRULHAR DESTE LADO DO OBSTÁCULO; PERSEGUINDO, PARA E ENCARA O
#     GRIMALKIN, SEM FICAR EMPURRANDO A PAREDE.
# A VERSÃO ANTERIOR USAVA is_on_wall(), QUE É O RESULTADO DO QUADRO PASSADO:
# ELE VIRAVA MAS A VELOCIDADE DAQUELE QUADRO JÁ TINHA SIDO DEFINIDA PRO LADO
# DA PAREDE, BATIA DE NOVO E VIRAVA DE NOVO -- A TREMIDA NOS CANTOS. E QUANDO
# SAÍA DO TERRITÓRIO (PERSEGUINDO, OU EMPURRADO) COM UM DEGRAU NO CAMINHO DE
# VOLTA, A REGRA DO TERRITÓRIO E A DA PAREDE O VIRAVAM UMA CONTRA A OUTRA.
#
# APARÊNCIA: A FOLHA DO PERSONAGEM QUE ELE VAI VIRAR AO SER CURADO
# (FalasFogueira, CAMPO "folha_zumbi"), MONTADA NO _ready. QUADROS DE 20 x 20:
#   LINHA 0: walk (4)   LINHA 1: hurt (2)   LINHA 2: tonto (4)   LINHA 3: parado (2)

enum ZumbiState {
	walk,
	hurt,
	tonto,
	repelido,
}

# NAVEGAÇÃO: O QUE HÁ NO CAMINHO, UM PASSO À FRENTE.
enum Caminho { livre, degrau, bloqueado }

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
# Area2D QUE CAUSA DANO POR CONTATO. OPCIONAL: SEM ELA O ZUMBI
# É INOFENSIVO, MAS O RESTO FUNCIONA.
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
@onready var forma: CollisionShape2D = $CollisionShape2D

@export_group("Identidade")
## ÚNICO EM TODO O JOGO. DECIDE QUAL PERSONAGEM ELE VIRA AO SER CURADO, A
## APARÊNCIA DELE COMO ZUMBI E A FALA NA FOGUEIRA.
## FLORESTA 1: floresta_gato_01 ... 05. FLORESTA 2: floresta2_gato_01 ... 04.
## VAZIO OU DESCONHECIDO: APARÊNCIA GENÉRICA, E O PERSONAGEM É ESCOLHIDO NA HORA
## DA CURA (O PRIMEIRO AINDA LIVRE).
@export var id: String = ""

@export_group("Comportamento")
## DESMARCADO: SÓ PATRULHA. MARCADO: PERSEGUE O GRIMALKIN QUANDO O VÊ.
@export var persegue: bool = false
@export var velocidade: float = 45.0
## QUANTOS PIXELS PRA CADA LADO DO PONTO ONDE ELE NASCEU. PAREDES, BEIRADAS E
## DEGRAUS ALTOS ENCURTAM ESSE TERRITÓRIO SOZINHOS.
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

const QUADRO := 20
const FOLHA_GENERICA := "res://sprites/zumbis/generico_zumbi.png"
# NOME, LINHA NA FOLHA, QUADROS, QUADROS POR SEGUNDO, REPETE
const ANIMACOES := [
	["walk", 0, 4, 6.0, true],
	["hurt", 1, 2, 10.0, false],
	["tonto", 2, 4, 6.0, true],
	["parado", 3, 2, 3.0, true],
]

# USADO SÓ SE A ANIMAÇÃO hurt NÃO EXISTIR. SEM O PLANO B O ESTADO TRAVA.
const HURT_FALLBACK = 0.25
# DISTÂNCIA, EM PIXELS, QUE ELE RECUA AO LEVAR GOLPE.
const RECUO = 16.0
# FREIO DO RECUO, EM PIXELS POR SEGUNDO AO QUADRADO (MULTIPLICADO POR delta).
const FREIO_RECUO = 400.0
# PERSEGUINDO, ABAIXO DESTA DISTÂNCIA HORIZONTAL ELE PARA EM VEZ DE ESCOLHER
# UM LADO. COM O GRIMALKIN BEM EM CIMA DELE, A DIREÇÃO TROCARIA TODO QUADRO.
const ZONA_MORTA = 6.0

# MAIOR DEGRAU QUE ELE SOBE PULANDO. UM TILE TEM 16 PX.
const ALTURA_DEGRAU := 18.0
# IMPULSO DO PULO DO DEGRAU: SOBE ~30 PX COM A GRAVIDADE PADRÃO (980).
const PULO := -245.0
const ESPERA_ENTRE_PULOS := 0.4
# PATRULHANDO, NÃO DESCE MAIS QUE UM DEGRAU: NUNCA CAI DE PLATAFORMA.
const QUEDA_PATRULHA := 18.0
# PERSEGUINDO, DESCE ATÉ TRÊS TILES ATRÁS DO GRIMALKIN. MAIS FUNDO QUE ISSO
# (UM ABISMO), PARA NA BEIRADA.
const QUEDA_PERSEGUICAO := 50.0
# FOLGA ALÉM DA BORDA DO CORPO NO TESTE DO CAMINHO. MAIOR QUE A MARGEM DE
# SEGURANÇA DA FÍSICA (0,08 PX), MENOR QUE UM PASSO VISÍVEL.
const PASSO_TESTE := 2.0

# EMPURRADO PELA BOLHA: VELOCIDADE PRA FORA E QUANTO TEMPO SEM SER EMPURRADO
# ATÉ ELE VOLTAR A ANDAR.
const VELOCIDADE_REPELIDO := 110.0
const FIM_REPELIDO := 0.2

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
var _desde_pulo: float = 1.0
var _meia_largura: float = 6.0


func _enter_tree() -> void:
	# GRUPO "zumbi" NO _enter_tree E NÃO NO _ready: O PORTAL CONTA OS ZUMBIS
	# NO _ready DELE, E ELE VEM ANTES DOS ZUMBIS NA ÁRVORE. O GODOT CHAMA O
	# _enter_tree DE TODA A CENA ANTES DE QUALQUER _ready, ENTÃO A CONTAGEM
	# JÁ ENXERGA TODOS. O gato_salvo TAMBÉM USA ESTE GRUPO PRA SE ASSUSTAR.
	add_to_group("zumbi")


func _ready() -> void:
	if id == "":
		id = _id_automatico()
	_montar_aparencia()
	if forma and forma.shape is CapsuleShape2D:
		_meia_largura = (forma.shape as CapsuleShape2D).radius
	_origem_x = global_position.x
	vida = vida_maxima
	go_to_walk_state()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	_desde_pulo += delta

	match status:
		ZumbiState.walk:
			walk_state()
		ZumbiState.hurt:
			hurt_state(delta)
		ZumbiState.tonto:
			tonto_state(delta)
		ZumbiState.repelido:
			repelido_state(delta)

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
	# RECUA PRA LONGE DE QUEM BATEU, NÃO PRA TRÁS DE ONDE ELE OLHA.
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
	if persegue and _ve_jogador():
		_perseguir()
	else:
		_patrulhar()


func _patrulhar() -> void:
	# 1) FORA DO TERRITÓRIO E INDO PRA MAIS LONGE: VOLTA.
	var desloc := global_position.x - _origem_x
	if absf(desloc) > raio_patrulha and signf(desloc) == float(direcao):
		virar()

	# 2) OBSTÁCULO À FRENTE: VIRA, E O TERRITÓRIO PASSA A TERMINAR AQUI.
	var c := _caminho(direcao, QUEDA_PATRULHA)
	if c == Caminho.bloqueado:
		var outro := _caminho(-direcao, QUEDA_PATRULHA)
		if outro == Caminho.bloqueado:
			# PRESO DOS DOIS LADOS: FICA PARADO SEM VIRAR. VIRAR A CADA QUADRO
			# FARIA O DESENHO PISCAR DE UM LADO PRO OUTRO.
			_parar()
			return
		# O CENTRO DO TERRITÓRIO VAI PRA LONGE DO OBSTÁCULO, COM ELE NA BEIRA:
		# SEM ISSO, FORA DO TERRITÓRIO, A REGRA 1 O VIRARIA DE VOLTA PRO
		# OBSTÁCULO NO QUADRO SEGUINTE.
		_origem_x = global_position.x - direcao * raio_patrulha
		virar()
		c = outro

	_andar(c, velocidade)


func _perseguir() -> void:
	var dx := _x_do_jogador() - global_position.x
	if absf(dx) <= ZONA_MORTA:
		_parar()
		return
	var dir := 1 if dx > 0.0 else -1
	if dir != direcao:
		direcao = dir
		_atualizar_flip()

	var c := _caminho(direcao, QUEDA_PERSEGUICAO)
	if c == Caminho.bloqueado:
		# O GRIMALKIN ESTÁ ATRÁS DE UMA PAREDE ALTA OU DO OUTRO LADO DE UM
		# ABISMO: PARA E ENCARA. EMPURRAR A PAREDE COM A ANIMAÇÃO DE ANDAR
		# PARECIA DEFEITO.
		_parar()
		return
	_andar(c, velocidade * 1.4)   # CORRE MAIS QUE PATRULHA


func _andar(c: Caminho, vel: float) -> void:
	if c == Caminho.degrau and is_on_floor() and _desde_pulo >= ESPERA_ENTRE_PULOS:
		velocity.y = PULO
		_desde_pulo = 0.0
	velocity.x = direcao * vel
	play("walk")


func _parar() -> void:
	velocity.x = 0.0
	play("parado")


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


func repelido_state(delta: float):
	# A BOLHA CHAMA repelir() TODO QUADRO EM QUE ELE ESTÁ DENTRO DELA. QUANDO
	# ELA PARA DE CHAMAR (ELE SAIU, OU ELA ACABOU), ELE FREIA E VOLTA A ANDAR.
	_tempo_estado += delta
	if _tempo_estado >= FIM_REPELIDO:
		velocity.x = move_toward(velocity.x, 0.0, FREIO_RECUO * delta)
		if is_zero_approx(velocity.x):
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


## CHAMADO PELA BOLHA DO ESCUDO A CADA QUADRO EM QUE ESTE ZUMBI ESTÁ DENTRO
## DELA. SÓ AFASTA: NÃO TIRA VIDA, NÃO TOCA A ANIMAÇÃO DE DANO E, ENQUANTO ESTÁ
## SENDO EMPURRADO, NÃO MACHUCA NEM ASSUSTA NINGUÉM. ELE RECUA DE FRENTE PRA
## BOLHA, COM A POSE PARADA, COMO QUEM É EMPURRADO SEM CONSEGUIR AVANÇAR.
## A VERSÃO ANTERIOR USAVA O ESTADO hurt, E A ANIMAÇÃO DE DANO FAZIA PARECER
## QUE A BOLHA ESTAVA BATENDO NOS GATOS.
func repelir(centro_x: float) -> void:
	if status == ZumbiState.tonto:
		return
	var dir := 1 if global_position.x >= centro_x else -1
	status = ZumbiState.repelido
	_tempo_estado = 0.0
	velocity.x = dir * VELOCIDADE_REPELIDO
	# OLHA PRA BOLHA (O LADO OPOSTO AO QUE ESTÁ INDO).
	if direcao != -dir:
		direcao = -dir
		_atualizar_flip()
	play("parado")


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
			# APARECE LÁ É O MESMO QUE O JOGADOR VIU SER CURADO.
			g.id = personagem.get("id", id)
		if "personagem" in g:
			g.personagem = personagem
		get_parent().add_child(g)
		g.global_position = global_position

	foi_curado.emit(id)
	queue_free()


# ──────────────────────────────────────────────── navegação

# O QUE HÁ UM PASSO À FRENTE, NA DIREÇÃO dir. queda_max: A MAIOR DESCIDA
# ACEITA ANTES DE CONSIDERAR A BEIRADA UM OBSTÁCULO.
# test_move() SIMULA O MOVIMENTO SEM MEXER NO CORPO: A RESPOSTA É SOBRE ESTE
# QUADRO, NÃO SOBRE O ANTERIOR, COMO A DE is_on_wall().
func _caminho(dir: int, queda_max: float) -> Caminho:
	# NO AR NÃO HÁ O QUE DECIDIR: ELE TERMINA O PULO OU A QUEDA.
	if not is_on_floor():
		return Caminho.livre
	# O TESTE ALCANÇA MEIO CORPO À FRENTE. COM UM ALCANCE DE SÓ 2 PX, UMA PAREDE
	# A 3 PX PASSAVA DESPERCEBIDA, O TESTE DE BEIRADA LOGO ABAIXO COMEÇAVA DE
	# DENTRO DELA E RESPONDIA "TEM CHÃO" -- NUM BURACO ESTREITO ELE ANDAVA E
	# VIRAVA SEM PARAR.
	var passo := Vector2(dir * (_meia_largura + PASSO_TESTE), 0.0)

	if test_move(global_transform, passo):
		# PAREDE. SE HÁ ESPAÇO ACIMA E O CAMINHO ESTÁ LIVRE UM DEGRAU MAIS ALTO,
		# É UM DEGRAU: SOBE PULANDO.
		var subir := Vector2(0.0, -ALTURA_DEGRAU)
		if not test_move(global_transform, subir) \
				and not test_move(global_transform.translated(subir), passo):
			return Caminho.degrau
		return Caminho.bloqueado

	# BEIRADA: TESTA A DESCIDA A PARTIR DO PONTO ONDE A FRENTE DO CORPO VAI
	# ESTAR. SEM CHÃO ATÉ queda_max, É BEIRADA FUNDA DEMAIS.
	if not test_move(global_transform.translated(passo), Vector2(0.0, queda_max)):
		return Caminho.bloqueado
	return Caminho.livre


# ──────────────────────────────────────────────── auxiliares

# DANO CHECADO TODO PASSO DE FÍSICA, COMO NOS ESPINHOS, EM VEZ DE body_entered.
# O SINAL SÓ DISPARA NA ENTRADA: QUEM CONTINUASSE ENCOSTADO DEPOIS DA
# INVULNERABILIDADE NÃO LEVAVA DANO NENHUM. TONTO OU EMPURRADO PELA BOLHA,
# ELE NÃO MACHUCA.
func _dano_por_contato() -> void:
	if hitbox == null or status == ZumbiState.tonto or status == ZumbiState.repelido:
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
	# O DESENHO OLHA PRA DIREITA.
	anim.flip_h = direcao < 0
	# A ÁREA DE DANO ACOMPANHA O LADO PRA ONDE ELE OLHA.
	if hitbox:
		hitbox.position.x = absf(hitbox.position.x) * direcao


# A FOLHA DO PERSONAGEM DESTE ID, OU A GENÉRICA. SEM FOLHA NENHUMA (ARQUIVO
# APAGADO), FICAM AS ANIMAÇÕES QUE ESTIVEREM NA CENA.
func _montar_aparencia() -> void:
	var p := FalasFogueira.personagem_por_id(id)
	var caminho: String = p.get("folha_zumbi", FOLHA_GENERICA)
	if not ResourceLoader.exists(caminho):
		return
	anim.sprite_frames = montar_quadros(load(caminho))


## MONTA AS QUATRO ANIMAÇÕES A PARTIR DE UMA FOLHA. static PRA PODER SER USADA
## FORA DAQUI (A PRÉVIA NA CENA gato_zumbi.tscn FOI MONTADA COM ELA).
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
			t.region = Rect2(i * QUADRO, a[1] * QUADRO, QUADRO, QUADRO)
			quadros.add_frame(nome, t)
	return quadros


# NOME DA CENA + NOME DO NÓ. O GODOT NÃO DEIXA DOIS IRMÃOS COM O MESMO NOME,
# ENTÃO ISSO É ÚNICO DENTRO DA CENA. RENOMEAR O NÓ MUDA O ID.
func _id_automatico() -> String:
	var cena := ""
	if owner and owner.scene_file_path != "":
		cena = owner.scene_file_path.get_file().get_basename()
	return "%s/%s" % [cena, name]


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
