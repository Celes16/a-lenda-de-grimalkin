extends Area2D
# FIM DO VILAREJO SEM PORTAL: A RUA CONTINUA, E ANDAR ATÉ O FIM DELA LEVA PRA
# PRÓXIMA CENA (A PRAÇA DA IGREJA).
#
# FAZ A MESMA CONTA DO PORTAL (entidades/portal.tscn): ENTRA NO GRUPO "portal",
# ENTÃO OS GATINHOS CURADOS ANDAM ATÉ AQUI E CONTAM COMO SALVOS AO CHEGAR.
# A DIFERENÇA É QUE NÃO PRECISA APERTAR E: BASTA O GRIMALKIN ENTRAR NA ÁREA.
#
# AO ENTRAR:
#   - SE AINDA HÁ GATINHO CURADO ANDANDO ATÉ AQUI, ESPERA ELE CHEGAR (O AVISO
#     DIZ ISSO). SEM ESSA ESPERA, CORRER NA FRENTE DEIXARIA PRA TRÁS UM GATO
#     QUE O JOGADOR JÁ CUROU;
#   - SE SOBROU ZUMBI SEM CURA, MOSTRA "UM AINDA DORME" POR 2 s E SEGUE, COMO
#     O PORTAL. SAIR DA ÁREA NESSE TEMPO CANCELA: DÁ PRA VOLTAR E CURAR.
#
# CENA:
#   SaidaRua (Area2D)           <- camada 4 (level), máscara 2 (jogador)
#   ├── CollisionShape2D        <- faixa alta no fim da rua
#   └── Aviso (Label)

## 0 = CONTA SOZINHO OS ZUMBIS DA CENA (O MESMO PADRÃO DO PORTAL).
@export var gatinhos_do_trecho: int = 0
@export_file("*.tscn") var cena_seguinte: String = ""
@export var grupo_do_jogador: String = "Player"
## SEGUNDOS COM O AVISO DE ZUMBI DEIXADO PRA TRÁS ANTES DE SEGUIR.
@export var espera_aviso: float = 2.0

var _jogador_dentro: bool = false
var _saindo: bool = false
var _t_aviso: float = -1.0

@onready var aviso: Label = $Aviso


func _ready() -> void:
	add_to_group("portal")
	var total: int = gatinhos_do_trecho
	if total <= 0:
		total = get_tree().get_nodes_in_group("zumbi").size()
	Estado.total_do_trecho = total
	Estado.marcar_inicio_do_trecho()
	aviso.visible = false
	body_entered.connect(func(c): if c.is_in_group(grupo_do_jogador): _jogador_dentro = true)
	body_exited.connect(_ao_sair)


func _ao_sair(c: Node) -> void:
	if not c.is_in_group(grupo_do_jogador):
		return
	_jogador_dentro = false
	# SAIU DURANTE O AVISO: DESISTIU DE IR, PROVAVELMENTE PRA CURAR QUEM FALTOU.
	_t_aviso = -1.0
	aviso.visible = false


func _process(delta: float) -> void:
	if _saindo or not _jogador_dentro:
		return

	if _gatinhos_a_caminho() > 0:
		aviso.text = "Espere os gatinhos."
		aviso.visible = true
		_t_aviso = -1.0
		return

	var faltam: int = Estado.faltam_no_trecho()
	if faltam <= 0:
		_sair()
		return

	if _t_aviso < 0.0:
		_t_aviso = 0.0
		aviso.text = "Um ainda dorme." if faltam == 1 else "%d ainda dormem." % faltam
		aviso.visible = true
	_t_aviso += delta
	if _t_aviso >= espera_aviso:
		_sair()


# GATINHOS CURADOS QUE AINDA NÃO CHEGARAM AQUI. OS QUE CHEGAM SAEM DA CENA
# (gato_salvo.gd, _chegar), ENTÃO BASTA CONTAR QUEM AINDA ESTÁ NO GRUPO.
func _gatinhos_a_caminho() -> int:
	var n := 0
	for g in get_tree().get_nodes_in_group("gato_salvo"):
		if "fase" in g and g.fase != g.Fase.chegou:
			n += 1
	return n


func _sair() -> void:
	if cena_seguinte == "":
		push_error("SaidaRua: campo Cena Seguinte vazio no Inspetor.")
		return
	_saindo = true
	aviso.visible = false
	Estado.confirmar_trecho()
	get_tree().change_scene_to_file.call_deferred(cena_seguinte)
