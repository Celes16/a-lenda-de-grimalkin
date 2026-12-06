extends Node
# AUTOLOAD: Estado
#
# TUDO QUE PRECISA SOBREVIVER ENTRE CENAS MORA AQUI: POÇÕES, BAÚS JÁ
# ABERTOS E QUAIS GATINHOS FORAM SALVOS. QUANDO A TOCHA EXISTIR,
# ENTRAM OS CHECKPOINTS E O RESET DE SEGMENTO NESTE MESMO ARQUIVO.

## O GRIMALKIN COMEÇA SEM NADA. AS PRIMEIRAS POÇÕES VÊM DA ÍRIS,
## NO FIM DO DIÁLOGO DE ABERTURA.
const POCOES_INICIAIS := 0
## CUSTO DE CURAR UM GATINHO.
const CUSTO_CURA := 1

## A HUD ESCUTA ESTE SINAL. ASSIM ELA NÃO PRECISA CHECAR O VALOR
## TODO FRAME -- SÓ REDESENHA QUANDO ALGO MUDA.
signal pocoes_mudaram(valor: int)
## EMITIDO QUANDO UM GATINHO CURADO CHEGA AO PORTAL.
signal gatinhos_mudaram(chegaram: int, total: int)

# ──────────────────────────────────────────────── recursos

var pocoes: int = POCOES_INICIAIS

## id DO BAÚ -> true. EVITA FARMAR O MESMO BAÚ VOLTANDO NA SALA.
var baus: Dictionary = {}

var falou_com_iris: bool = false

# ──────────────────────────────────────────────── trecho atual

## QUANTOS GATINHOS O TRECHO ATUAL TEM. O PORTAL PREENCHE NO _ready.
var total_do_trecho: int = 0
## QUANTOS JÁ CHEGARAM AO PORTAL NESTE TRECHO.
var gatinhos_no_portal: int = 0

# ──────────────────────────────────────────────── progresso do jogo

## IDS DOS GATINHOS SALVOS, NA ORDEM EM QUE FORAM CURADOS.
## É ISSO QUE A FOGUEIRA LÊ PRA SABER QUEM APARECE E COM QUAL FALA.
var salvos_ids: Array[String] = []
## QUANTOS FORAM DEIXADOS PRA TRÁS EM CADA TRECHO.
## O FINAL DO JOGO LÊ ESTA LISTA.
var deixados: Array[int] = []


# ──────────────────────────────────────────────── poções

func ganhar_pocoes(qtd: int) -> void:
	pocoes += qtd
	pocoes_mudaram.emit(pocoes)


func gastar_pocoes(qtd: int) -> bool:
	if pocoes < qtd:
		return false
	pocoes -= qtd
	pocoes_mudaram.emit(pocoes)
	return true


# ──────────────────────────────────────────────── baús

func abrir_bau(id: String) -> void:
	baus[id] = true


func bau_ja_aberto(id: String) -> bool:
	return baus.get(id, false)


# ──────────────────────────────────────────────── gatinhos

## CHAMADO PELO gato_salvo.gd QUANDO ELE ALCANÇA O PORTAL.
func gatinho_chegou(id: String) -> void:
	if id != "" and not salvos_ids.has(id):
		salvos_ids.append(id)
	gatinhos_no_portal += 1
	gatinhos_mudaram.emit(gatinhos_no_portal, total_do_trecho)


func faltam_no_trecho() -> int:
	return maxi(total_do_trecho - gatinhos_no_portal, 0)


## CHAMADO PELO PORTAL AO ATRAVESSAR. FECHA A CONTA DO TRECHO.
## O PORTAL NÃO TRANCA -- QUEM PASSA INCOMPLETO PASSA MESMO ASSIM,
## E A AUSÊNCIA APARECE NA FOGUEIRA E NO FINAL.
func confirmar_trecho() -> void:
	deixados.append(faltam_no_trecho())
	gatinhos_no_portal = 0
	total_do_trecho = 0


## TOTAL DE GATINHOS SALVOS NO JOGO INTEIRO. É O QUE O FINAL LÊ.
func total_salvos() -> int:
	return salvos_ids.size()


## TOTAL DE GATINHOS DEIXADOS PRA TRÁS EM TODOS OS TRECHOS.
func total_deixados() -> int:
	var soma := 0
	for n in deixados:
		soma += n
	return soma

# ──────────────────────────────────────────────── retomada do trecho

var _inicio_do_trecho: Dictionary = {}

func marcar_inicio_do_trecho() -> void:
	# duplicate() E NÃO A REFERÊNCIA DIRETA: Dictionary E Array SÃO PASSADOS
	# POR REFERÊNCIA EM GDSCRIPT. SEM A CÓPIA, ABRIR UM BAÚ DEPOIS DO
	# INSTANTÂNEO ALTERARIA O PRÓPRIO INSTANTÂNEO.
	_inicio_do_trecho = {
		"pocoes": pocoes,
		"baus": baus.duplicate(),
		"salvos_ids": salvos_ids.duplicate(),
	}

func resetar_trecho() -> void:
	# CENA SEM PORTAL (ABERTURA, ACAMPAMENTO): NÃO HÁ TRECHO A RESTAURAR.
	if _inicio_do_trecho.is_empty():
		return

	pocoes = _inicio_do_trecho["pocoes"]
	baus = _inicio_do_trecho["baus"].duplicate()
	# assign() COPIA O CONTEÚDO SEM DEPENDER DA CHECAGEM DE TIPO EM TEMPO
	# DE EXECUÇÃO -- salvos_ids É Array[String] E O DICIONÁRIO GUARDA Variant.
	salvos_ids.assign(_inicio_do_trecho["salvos_ids"])

	gatinhos_no_portal = 0


	pocoes_mudaram.emit(pocoes)
	gatinhos_mudaram.emit(gatinhos_no_portal, total_do_trecho)

# ──────────────────────────────────────────────── reinício

func resetar() -> void:
	pocoes = POCOES_INICIAIS
	baus.clear()
	falou_com_iris = false
	salvos_ids.clear()
	deixados.clear()
	gatinhos_no_portal = 0
	total_do_trecho = 0
	_inicio_do_trecho.clear()
	pocoes_mudaram.emit(pocoes)
