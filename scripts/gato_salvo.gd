extends CharacterBody2D
# GATINHO CURADO, ANDANDO ATÉ O PORTAL.
#
# INSTANCIADO PELO gato_zumbi.gd NO MOMENTO DA CURA, NA MESMA POSIÇÃO.
# O ZUMBI DIZ QUAL PERSONAGEM DA FOGUEIRA ELE É (TOMIL, PÊSSEGO...), E ESTE
# SCRIPT MONTA AS ANIMAÇÕES DAQUELE PERSONAGEM: O GATO QUE ANDA ATÉ O PORTAL
# É O MESMO QUE APARECE SENTADO NA FOGUEIRA.
#
# O DESAFIO É ESCOLTAR: ZUMBI PERTO OU LASER DE ROBÔ FAZ O GATINHO SE
# ENCOLHER E RECUAR, PERDENDO CAMINHO ANDADO. DENTRO DA BOLHA DO ESCUDO
# (TECLA K) ELE NÃO SE ASSUSTA COM NADA. ELE NUNCA SE PERDE -- A POÇÃO JÁ FOI GASTA,
# ENTÃO O CUSTO É TEMPO E PROGRESSO, NÃO PREJUÍZO IRRECUPERÁVEL.
#
# CENA:
#   GatoSalvo (CharacterBody2D)
#   ├── AnimatedSprite2D    <- as animações vêm da folha do personagem
#   └── CollisionShape2D    <- CapsuleShape2D, só pro chão
#
# FOLHA DO PERSONAGEM (sprites/acampamento/gatos/NOME_curado.png), QUADROS
# DE 20 x 20 PX, UMA ANIMAÇÃO POR LINHA:
#   0: curado  (6 quadros) -- clarão e estrelas, toca uma vez na cura
#   1: walk    (4 quadros) -- de perfil, andando pra direita
#   2: hurt    (2 quadros) -- de frente, assustado
#   3: parado  (2 quadros) -- de frente, igual ao da fogueira

enum Fase { surgindo, andando, assustado, chegou }

const QUADRO := 20
## FOLHA USADA SE O ZUMBI NÃO TROUXER PERSONAGEM (MAIS ZUMBIS DO QUE
## PERSONAGENS EM FalasFogueira). O GATO APARECE, SÓ NÃO TEM FALA PRÓPRIA.
const FOLHA_PADRAO := "res://sprites/acampamento/gatos/pessego_curado.png"
# NOME, LINHA NA FOLHA, QUANTIDADE DE QUADROS, QUADROS POR SEGUNDO, REPETE
const ANIMACOES := [
	["curado", 0, 6, 10.0, false],
	["walk", 1, 4, 8.0, true],
	["hurt", 2, 2, 8.0, true],
	["parado", 3, 2, 6.0, true],
]

@export_group("Identidade")
## VEM DO ZUMBI QUE FOI CURADO. VIAJA ATÉ A FOGUEIRA E DECIDE QUAL
## FALA ESTE GATINHO VAI TER LÁ.
@export var id: String = ""
## O DICIONÁRIO DO PERSONAGEM EM FalasFogueira. PREENCHIDO PELO ZUMBI ANTES
## DE ADICIONAR ESTE NÓ NA CENA.
var personagem: Dictionary = {}

@export_group("Animações")
## NOME DA ANIMAÇÃO DE CAMINHADA NO SEU SpriteFrames.
@export var anim_andar: String = "walk"
## ANIMAÇÃO DE SUSTO. "hurt" LÊ MELHOR QUE UMA POSE PARADA -- O JOGADOR
## PRECISA VER QUE ALGO ACONTECEU, SENÃO PARECE QUE O JOGO TRAVOU.
@export var anim_assustado: String = "hurt"
## ANIMAÇÃO DA CURA, TOCADA UMA VEZ ANTES DE ELE COMEÇAR A ANDAR.
@export var anim_surgir: String = "curado"
## ANIMAÇÃO PARADA, QUANDO NÃO HÁ PORTAL PRA ONDE IR.
@export var anim_parado: String = "parado"

@export_group("Movimento")
@export var velocidade: float = 50.0
## IMPULSO DO PULO. SÓ PRECISA VENCER OS DEGRAUS DO CENÁRIO.
@export var forca_pulo: float = -230.0
## SEGUNDOS ENCOLHIDO DEPOIS DO SUSTO, JÁ COM O CENÁRIO LIMPO.
@export var tempo_recuperando: float = 1.0

@export_group("Escolta")
## DISTÂNCIA, EM PIXELS NA TELA, EM QUE UM ZUMBI EM PÉ ASSUSTA O GATINHO.
@export var raio_susto: float = 40.0
## QUANTOS PIXELS O GATINHO RECUA AO SE ASSUSTAR. É O QUE DÁ PESO À
## ESCOLTA: DEIXAR UM ZUMBI CHEGAR PERTO CUSTA CAMINHO ANDADO.
@export var recuo: float = 90.0
## RECUO QUANDO UM LASER ACERTA. MENOR QUE O DO ZUMBI: O ROBÔ ATIRA DE NOVO A
## CADA DOIS SEGUNDOS, E COM 90 PX POR TIRO O GATO VOLTARIA MAIS DO QUE ANDA,
## MESMO COM O GRIMALKIN AO LADO DELE.
@export var recuo_laser: float = 40.0
## SE ELE NÃO CHEGAR EM TANTOS SEGUNDOS, CONTA COMO SALVO E SOME.
## É A REDE CONTRA BLOCO MAL POSICIONADO -- O RELÓGIO PAUSA ENQUANTO
## ELE ESTÁ ASSUSTADO, SENÃO ELA ANULARIA O DESAFIO DA ESCOLTA.
@export var tempo_maximo: float = 30.0

@export_group("Risco")
## DESMARCADO: O GATINHO NUNCA SE PERDE, SÓ RECUA E ESPERA.
## MARCADO: ZUMBI ENCOSTOU, GATINHO PERDIDO. MAIS TENSO, MAS A POÇÃO
## JÁ FOI GASTA -- SÓ USE SE DEIXAR POÇÕES EXTRAS NO TRECHO.
@export var pode_ser_perdido: bool = false

@export_group("Destino")
## GRUPO DO NÓ DE DESTINO. O PORTAL ENTRA NESSE GRUPO SOZINHO.
@export var grupo_do_portal: String = "portal"
## A QUE DISTÂNCIA DO PORTAL ELE É CONSIDERADO CHEGADO.
@export var distancia_chegada: float = 16.0

signal chegou_no_portal(id: String)
signal se_assustou(id: String)
signal se_perdeu(id: String)

# INTERVALO MÍNIMO ENTRE DOIS PULOS. SEM ISSO ELE PULA TODO FRAME
# ENCOSTADO NA PAREDE E FICA TREMENDO NO AR.
const ESPERA_ENTRE_PULOS := 0.4
# FREIO DO RECUO, EM PIXELS POR SEGUNDO AO QUADRADO. A VERSÃO ANTERIOR
# TIRAVA 100 DE VELOCIDADE POR QUADRO E ZERAVA O RECUO DE 90 NO PRIMEIRO
# QUADRO -- O GATINHO ANDAVA 1 OU 2 PX PRA TRÁS.
const FREIO_RECUO := 400.0

var fase: Fase = Fase.surgindo

var _destino: Node2D = null
var _tempo: float = 0.0
var _vivendo: float = 0.0
var _desde_pulo: float = 0.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D


func _enter_tree() -> void:
	# O ZUMBI CONSULTA ESTE GRUPO NA HORA DA CURA PRA NÃO DAR O MESMO
	# PERSONAGEM A DOIS GATOS QUE AINDA ESTÃO ANDANDO ATÉ O PORTAL.
	add_to_group("gato_salvo")


func _ready() -> void:
	var caminho: String = personagem.get("folha_curado", FOLHA_PADRAO)
	anim.sprite_frames = montar_quadros(load(caminho))
	_achar_portal()
	_tempo = 0.0
	_tocar(anim_surgir)


## MONTA AS QUATRO ANIMAÇÕES A PARTIR DA FOLHA DO PERSONAGEM. static PRA PODER
## SER USADA FORA DAQUI (A PRÉVIA NA CENA gato_salvo.tscn FOI MONTADA COM ELA).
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
			# NO PARADO, O OLHO ABERTO DURA BEM MAIS QUE A PISCADA.
			var duracao := 12.0 if (nome == &"parado" and i == 0) else 1.0
			quadros.add_frame(nome, t, duracao)
	return quadros


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	_desde_pulo += delta

	# O RELÓGIO DE SEGURANÇA SÓ CORRE ENQUANTO ELE ESTÁ LIVRE PRA ANDAR.
	# ASSIM ELE SALVA DE CENÁRIO MAL MONTADO, MAS NÃO RESOLVE O DESAFIO
	# DE ESCOLTA SOZINHO -- SE HÁ ZUMBI PERTO, O GATINHO ESPERA VOCÊ.
	if fase == Fase.andando:
		_vivendo += delta
		if _vivendo >= tempo_maximo:
			_chegar()
			return

	match fase:
		Fase.surgindo:  _surgindo(delta)
		Fase.andando:   _andando()
		Fase.assustado: _assustado(delta)
		Fase.chegou:    velocity.x = 0.0

	move_and_slide()


# ──────────────────────────────────────────────── fases

# PARADO ENQUANTO O CLARÃO DA CURA TOCA. NESSA HORA ELE NÃO SE ASSUSTA: O
# JOGADOR ACABOU DE GASTAR UMA POÇÃO E PRECISA VER O GATO APARECER.
func _surgindo(delta: float) -> void:
	velocity.x = 0.0
	_tempo += delta
	var frames := anim.sprite_frames
	var duracao := frames.get_frame_count(anim_surgir) / frames.get_animation_speed(anim_surgir)
	if _tempo >= duracao:
		_tempo = 0.0
		fase = Fase.andando


func _andando() -> void:
	var zumbi := _zumbi_por_perto()
	if zumbi != null:
		_assustar(zumbi.global_position.x, recuo)
		return

	if _destino == null or not is_instance_valid(_destino):
		velocity.x = 0.0
		_tocar(anim_parado)
		return

	var dx := _destino.global_position.x - global_position.x
	if absf(dx) <= distancia_chegada:
		_chegar()
		return

	var dir := 1 if dx > 0.0 else -1
	velocity.x = dir * velocidade
	anim.flip_h = dir < 0
	_tocar(anim_andar)

	# BATEU NUM DEGRAU: PULA. É O QUE PERMITE ELE ATRAVESSAR UM CENÁRIO
	# COM BLOCOS SEM PRECISAR DE NAVEGAÇÃO DE VERDADE.
	if is_on_wall() and is_on_floor() and _desde_pulo >= ESPERA_ENTRE_PULOS:
		velocity.y = forca_pulo
		_desde_pulo = 0.0


func _assustado(delta: float) -> void:
	_tocar(anim_assustado)

	# O RECUO VAI PERDENDO FORÇA EM VEZ DE PARAR DE UMA VEZ.
	velocity.x = move_toward(velocity.x, 0.0, FREIO_RECUO * delta)

	# SÓ COMEÇA A CONTAR DEPOIS QUE NÃO HÁ MAIS ZUMBI POR PERTO.
	# ENQUANTO HOUVER, ELE FICA ALI -- É O GRIMALKIN QUE PRECISA RESOLVER.
	if _zumbi_por_perto() != null:
		_tempo = 0.0
		return

	_tempo += delta
	if _tempo >= tempo_recuperando:
		fase = Fase.andando


## CHAMADO PELO laser.gd QUANDO O TIRO ACERTA ESTE GATINHO.
func atingido_por_laser(origem_x: float) -> void:
	if fase == Fase.chegou:
		return
	# UM SEGUNDO LASER COM ELE JÁ ENCOLHIDO REINICIA O SUSTO E O EMPURRA DE NOVO.
	if fase == Fase.assustado:
		fase = Fase.andando
	# O TIRO SEMPRE EMPURRA PRA TRÁS, PRA LONGE DO PORTAL. EMPURRAR PRA LONGE DO
	# PONTO DE IMPACTO DAVA UM LADO QUASE ALEATÓRIO (O LASER ACERTA PRATICAMENTE
	# EM CIMA DO GATO), E METADE DOS TIROS JOGAVA O GATO PRA FRENTE: NO TESTE,
	# QUATRO ACERTOS ATRASARAM A TRAVESSIA EM MENOS DE DOIS SEGUNDOS.
	if _destino != null and is_instance_valid(_destino):
		origem_x = global_position.x + signf(_destino.global_position.x - global_position.x)
	_assustar(origem_x, recuo_laser)


# origem_x: DE ONDE VEIO O SUSTO. distancia: QUANTOS PIXELS ELE RECUA.
func _assustar(origem_x: float, distancia: float) -> void:
	if pode_ser_perdido:
		se_perdeu.emit(id)
		queue_free()
		return

	if fase == Fase.assustado:
		return

	fase = Fase.assustado
	_tempo = 0.0

	# EMPURRA PRA LONGE DO ZUMBI OU DO LASER. ISSO FAZ O GATINHO PERDER
	# CAMINHO ANDADO -- É O CUSTO DE DEIXAR O PERIGO CHEGAR PERTO DELE.
	# A VELOCIDADE INICIAL SAI DA DISTÂNCIA: COM O FREIO CONSTANTE, ELE
	# PERCORRE EXATAMENTE distancia PIXELS ATÉ PARAR (v² = 2·a·d).
	var dir := 1.0 if global_position.x > origem_x else -1.0
	velocity.x = dir * sqrt(2.0 * FREIO_RECUO * distancia)
	velocity.y = -80.0
	anim.flip_h = dir < 0

	se_assustou.emit(id)


func _chegar() -> void:
	fase = Fase.chegou
	velocity = Vector2.ZERO
	Estado.gatinho_chegou(id)
	chegou_no_portal.emit(id)
	# TODO: PARTÍCULA OU CLARÃO NO PORTAL QUANDO ELE ENTRA.
	queue_free()


# ──────────────────────────────────────────────── auxiliares

# DEVOLVE O ZUMBI EM PÉ MAIS PRÓXIMO DENTRO DE raio_susto, OU null.
# USA O GRUPO "zumbi", QUE O PRÓPRIO gato_zumbi.gd PREENCHE.
func _zumbi_por_perto() -> Node2D:
	# DENTRO DA BOLHA NENHUM ZUMBI ASSUSTA. A BOLHA EMPURRA OS ZUMBIS ATÉ A
	# BORDA DELA, E UM GATO PERTO DA BORDA FICARIA A MENOS DE raio_susto DE UM
	# ZUMBI QUE ESTÁ DO LADO DE FORA.
	if Escudo.protege(get_tree(), global_position):
		return null
	var mais_perto: Node2D = null
	var menor := raio_susto
	for z in get_tree().get_nodes_in_group("zumbi"):
		# ZUMBI TONTO NÃO ASSUSTA NINGUÉM: ELE ESTÁ CAÍDO NO CHÃO.
		if z.has_method("esta_tonto") and z.esta_tonto():
			continue
		var d := global_position.distance_to(z.global_position)
		if d <= menor:
			menor = d
			mais_perto = z
	return mais_perto


func _achar_portal() -> void:
	var alvos := get_tree().get_nodes_in_group(grupo_do_portal)
	if alvos.is_empty():
		push_error("GatoSalvo: nenhum nó no grupo \"%s\"" % grupo_do_portal)
		return
	_destino = alvos[0]


func _tocar(nome: String) -> void:
	if nome == "" or anim.sprite_frames == null:
		return
	if not anim.sprite_frames.has_animation(nome):
		return
	if anim.animation != nome:
		anim.play(nome)
