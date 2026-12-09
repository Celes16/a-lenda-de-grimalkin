extends Node2D
# CHEGADA AO CASTELO: A PONTE SOBRE O FOSSO DE ÁCIDO E A FACHADA DO VERMIS.
#
# ROTEIRO:
#   1. NA PONTE (x_gatilho), O GRIMALKIN PARA E A CÂMERA SOBE PELA FACHADA ATÉ
#      A JANELA VERDE DA TORRE. NARRAÇÃO E UMA FALA DO GRIMALKIN.
#   2. A CÂMERA VOLTA E O JOGO SEGUE.
#   3. PERTO DO PORTÃO (x_portao), A GRADE SOBE SOZINHA, COM A TELA TREMENDO.
#      O VERMIS ESTÁ DEIXANDO ELE ENTRAR -- É ISSO QUE A CENA QUER DIZER.
#   4. ENTRANDO NO PORTÃO, A TELA ESCURECE E O CASTELO COMEÇA.
#
# CENA (O QUE ESTE SCRIPT PROCURA):
#   Camera, CaixaDialogo, Grade (Sprite2D), Bloqueio (StaticBody2D no portão),
#   Entrada (Area2D dentro do portão), Escuro (CanvasLayer > ColorRect)

@export var retrato_grimalkin: Texture2D
@export_file("*.tscn") var cena_seguinte: String = "res://scene/castelo.tscn"
## ONDE A CÂMERA PARA LÁ EM CIMA (CENTRO DA TELA, NO MUNDO).
@export var ponto_da_janela: Vector2 = Vector2(840, -60)
@export var x_gatilho: float = 520.0
@export var x_portao: float = 760.0

const FALAS := [
	{"narracao": true, "texto": "O castelo do Vermis. Do alto da torre, a janela verde ilumina a serra inteira."},
	{"narracao": true, "texto": "Em cada parede, o mesmo rosto: o rato olhando para quem chega."},
	{"quem": "grimalkin", "texto": "Foi daqui que o soro desceu para a vila. É daqui que ele vai parar de descer."},
]

enum Etapa { andando, olhando, livre, abrindo, aberto, entrando }

var etapa: Etapa = Etapa.andando

@onready var camera: Camera2D = $Camera
@onready var caixa = $CaixaDialogo
@onready var grade: Node2D = $Grade
@onready var bloqueio: StaticBody2D = $Bloqueio
@onready var entrada: Area2D = $Entrada
@onready var escuro: ColorRect = $Escuro/Cor


func _ready() -> void:
	escuro.color.a = 0.0
	entrada.body_entered.connect(_ao_entrar)


func _process(_delta: float) -> void:
	var x := _x_jogador()
	match etapa:
		Etapa.andando:
			if x >= x_gatilho:
				_olhar_o_castelo()
		Etapa.livre:
			if x >= x_portao:
				_abrir_portao()


func _olhar_o_castelo() -> void:
	etapa = Etapa.olhando
	var p = _jogador()
	if p and p.has_method("congelar"):
		p.congelar(true)
	# A CÂMERA PARA DE SEGUIR O GRIMALKIN (target = null) E SOBE SOZINHA.
	camera.target = null
	camera.offset = Vector2.ZERO
	var t := create_tween()
	t.tween_property(camera, "global_position", ponto_da_janela, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.4)
	t.tween_callback(_falar)


func _falar() -> void:
	var linhas: Array = []
	for l in FALAS:
		if l.get("quem", "") == "grimalkin":
			linhas.append({"nome": "Grimalkin", "retrato": retrato_grimalkin, "texto": l["texto"]})
		else:
			linhas.append(l)
	caixa.iniciar(linhas)
	await caixa.dialogo_terminou
	var p = _jogador()
	# A CAIXA DESCONGELA O GRIMALKIN AO FECHAR; ELE FICA PARADO ATÉ A CÂMERA
	# VOLTAR, SENÃO A CÂMERA VOLTARIA PRO LUGAR ONDE ELE ESTAVA, NÃO ONDE ESTÁ.
	if p.has_method("congelar"):
		p.congelar(true)
	var t := create_tween()
	t.tween_property(camera, "global_position", p.global_position, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	camera.target = p
	if p.has_method("congelar"):
		p.congelar(false)
	etapa = Etapa.livre


func _abrir_portao() -> void:
	etapa = Etapa.abrindo
	var p = _jogador()
	if p and p.has_method("congelar"):
		p.congelar(true)
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_property(grade, "position:y", grade.position.y - 58.0, 1.6).set_trans(Tween.TRANS_LINEAR)
	t.parallel().tween_method(_tremer, 1.0, 0.0, 1.6)
	t.tween_callback(func():
		camera.offset = Vector2.ZERO
		bloqueio.process_mode = Node.PROCESS_MODE_DISABLED
		bloqueio.get_node("CollisionShape2D").set_deferred("disabled", true)
		if p and p.has_method("congelar"):
			p.congelar(false)
		etapa = Etapa.aberto)


func _tremer(forca: float) -> void:
	camera.offset = Vector2(randf_range(-2, 2), randf_range(-1, 1)) * forca


func _ao_entrar(c: Node) -> void:
	if etapa == Etapa.entrando or not c.is_in_group("Player"):
		return
	etapa = Etapa.entrando
	if c.has_method("congelar"):
		c.congelar(true)
	var t := create_tween()
	t.tween_property(escuro, "color:a", 1.0, 0.8)
	await t.finished
	Estado.marcar_inicio_do_trecho()
	get_tree().change_scene_to_file(cena_seguinte)


func _jogador():
	var j := get_tree().get_nodes_in_group("Player")
	return j[0] if not j.is_empty() else null


func _x_jogador() -> float:
	var p = _jogador()
	if p == null:
		return -INF
	return p.centro_x() if p.has_method("centro_x") else p.global_position.x
