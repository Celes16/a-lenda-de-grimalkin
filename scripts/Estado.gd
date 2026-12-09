extends Node
# AUTOLOAD: Estado
#
# TUDO QUE PRECISA SOBREVIVER ENTRE CENAS MORA AQUI: POÇÕES, LATAS DE SALMÃO,
# CARGAS DO ESCUDO, BAÚS JÁ ABERTOS E QUAIS GATINHOS FORAM SALVOS.

## O GRIMALKIN COMEÇA SEM NADA. AS PRIMEIRAS POÇÕES VÊM DA ÍRIS,
## NO FIM DO DIÁLOGO DE ABERTURA.
const POCOES_INICIAIS := 0
## CUSTO DE CURAR UM GATINHO.
const CUSTO_CURA := 1

## QUANTAS LATAS DE SALMÃO O GRIMALKIN CONSEGUE CARREGAR. COM O LIMITE, A
## LATA QUE SOBRA NO CHÃO OBRIGA A ESCOLHER: COMER AGORA OU DEIXAR PRA TRÁS.
const MAX_LATAS := 3
## QUANTOS PONTOS DE VIDA UMA LATA DEVOLVE (A VIDA MÁXIMA É 5).
const CURA_DA_LATA := 2
## CARGAS DO ESCUDO QUE O GATO DO ACAMPAMENTO ENTREGA. NÃO VOLTAM SOZINHAS:
## SÓ AS FOGUEIRAS E OS FRASCOS DE LUZ DO CASTELO DEVOLVEM CARGAS.
const ESCUDOS_DO_PRESENTE := 4
## LIMITE DE CARGAS. É ALTO DE PROPÓSITO (NINGUÉM CHEGA PERTO JOGANDO): SÓ
## EXISTE PRA O CONTADOR DA HUD NUNCA PASSAR DE UM ALGARISMO.
const MAX_ESCUDOS := 9

## TECLAS DAS DUAS AÇÕES NOVAS. AS AÇÕES SÃO CRIADAS NO _ready ABAIXO SE NÃO
## EXISTIREM NO MAPA DE ENTRADA DO PROJETO.
const TECLA_SALMAO := KEY_I
const TECLA_ESCUDO := KEY_K

## A HUD ESCUTA ESTES SINAIS. ASSIM ELA NÃO PRECISA CHECAR O VALOR
## TODO FRAME -- SÓ REDESENHA QUANDO ALGO MUDA.
signal pocoes_mudaram(valor: int)
signal latas_mudaram(valor: int)
signal escudos_mudaram(valor: int)
## EMITIDO QUANDO O GATO DO ACAMPAMENTO ENSINA O SALMÃO E O ESCUDO.
signal presente_recebido
## EMITIDO QUANDO UM GATINHO CURADO CHEGA AO PORTAL.
signal gatinhos_mudaram(chegaram: int, total: int)

# ──────────────────────────────────────────────── recursos

var pocoes: int = POCOES_INICIAIS
var latas: int = 0
var escudos: int = 0
## true DEPOIS DA CONVERSA NO ACAMPAMENTO. É O QUE MOSTRA OS CONTADORES NOVOS
## NA HUD.
var recebeu_presente: bool = false
## NOMES DAS FOGUEIRAS ("acampamento", "acampamento2") ONDE O GRIMALKIN JÁ
## RECEBEU A AJUDA. CADA FOGUEIRA ENTREGA UMA VEZ, E A SAÍDA DELA SÓ DESTRANCA
## DEPOIS DISSO.
var fogueiras_concluidas: Array[String] = []

## id DO BAÚ -> true. EVITA FARMAR O MESMO BAÚ VOLTANDO NA SALA.
var baus: Dictionary = {}

var falou_com_iris: bool = false

## ENCONTROS QUE JÁ ACONTECERAM ("ferrugem_apresentado", "ferrugem_poupado"...).
## FICA FORA DA FOTO DO TRECHO DE PROPÓSITO: MORRER NA LUTA COM O FERRUGEM
## VOLTA AS LATAS E OS ESCUDOS PRO COMEÇO DA LUTA, MAS A CONVERSA DE
## APRESENTAÇÃO JÁ ACONTECEU E NÃO SE REPETE. SÓ O resetar() (MENU) APAGA.
var encontros: Dictionary = {}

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


func _ready() -> void:
	# AS AÇÕES SÃO GARANTIDAS AQUI, E NÃO SÓ NO MAPA DE ENTRADA DO PROJETO:
	# ASSIM AS TECLAS FUNCIONAM MESMO SEM MEXER NAS CONFIGURAÇÕES DO PROJETO.
	# SE A AÇÃO JÁ EXISTIR LÁ (COM OUTRA TECLA, POR EXEMPLO), ELA É RESPEITADA.
	# O AUTOLOAD RODA ANTES DE QUALQUER CENA, ENTÃO O MENU DE OPÇÕES JÁ
	# ENCONTRA AS DUAS AÇÕES NA ABA CONTROLES.
	_garantir_acao("comer_salmao", TECLA_SALMAO)
	_garantir_acao("escudo", TECLA_ESCUDO)


func _garantir_acao(acao: String, tecla: Key) -> void:
	if InputMap.has_action(acao):
		return
	InputMap.add_action(acao)
	var ev := InputEventKey.new()
	# physical_keycode, COMO AS OUTRAS AÇÕES DO PROJETO: A TECLA FICA NO MESMO
	# LUGAR EM QUALQUER LAYOUT DE TECLADO.
	ev.physical_keycode = tecla
	InputMap.action_add_event(acao, ev)


## NOME DA PRIMEIRA TECLA DE UMA AÇÃO ("I", "K"...). AS FALAS DO ACAMPAMENTO
## USAM ISTO: SE A TECLA MUDAR NO MAPA DE ENTRADA, O TEXTO MUDA JUNTO.
func nome_da_tecla(acao: String) -> String:
	if not InputMap.has_action(acao):
		return "?"
	for ev in InputMap.action_get_events(acao):
		if ev is InputEventKey:
			var codigo: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			return OS.get_keycode_string(codigo)
	return "?"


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

# ──────────────────────────────────────────────── salmão

## DEVOLVE false COM A BOLSA CHEIA. A LATA QUE CHAMOU FICA NO CHÃO.
func ganhar_lata() -> bool:
	if latas >= MAX_LATAS:
		return false
	latas += 1
	latas_mudaram.emit(latas)
	return true


func usar_lata() -> bool:
	if latas <= 0:
		return false
	latas -= 1
	latas_mudaram.emit(latas)
	return true

# ──────────────────────────────────────────────── escudo

func gastar_escudo() -> bool:
	if escudos <= 0:
		return false
	escudos -= 1
	escudos_mudaram.emit(escudos)
	return true


## FRASCO DE LUZ DO CASTELO: UMA CARGA A MAIS. DEVOLVE false NO LIMITE, E O
## FRASCO QUE CHAMOU FICA ONDE ESTÁ.
func ganhar_escudo() -> bool:
	if escudos >= MAX_ESCUDOS:
		return false
	escudos += 1
	escudos_mudaram.emit(escudos)
	return true


## CHAMADO NO FIM DA CONVERSA QUE ENTREGA A AJUDA DE UMA FOGUEIRA. ENCHE O
## ESCUDO E AS LATAS ATÉ OS VALORES PEDIDOS (NUNCA TIRA: QUEM CHEGA COM MAIS
## LATAS DO QUE A FOGUEIRA DÁ FICA COM AS SUAS). SÓ VALE UMA VEZ POR FOGUEIRA:
## FALAR DE NOVO COM O GATO NÃO DEVOLVE O QUE FOI GASTO.
func receber_ajuda(fogueira: String, qtd_escudos: int, qtd_latas: int) -> void:
	if fogueiras_concluidas.has(fogueira):
		return
	fogueiras_concluidas.append(fogueira)
	recebeu_presente = true
	escudos = maxi(escudos, qtd_escudos)
	latas = clampi(maxi(latas, qtd_latas), 0, MAX_LATAS)
	escudos_mudaram.emit(escudos)
	latas_mudaram.emit(latas)
	presente_recebido.emit()


## ENTREGA SÓ O AMULETO, SEM PASSAR POR FOGUEIRA. USADO PELO DebugFase PRA
## TESTAR UMA FASE DIRETO PELO EDITOR.
func receber_presente() -> void:
	if recebeu_presente:
		return
	recebeu_presente = true
	escudos = ESCUDOS_DO_PRESENTE
	escudos_mudaram.emit(escudos)
	presente_recebido.emit()

# ──────────────────────────────────────────────── encontros

func marcar_encontro(id: String) -> void:
	encontros[id] = true


func ja_encontrou(id: String) -> bool:
	return encontros.get(id, false)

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
	# NOVO PONTO DE PARTIDA: O QUE VALE DAQUI PRA FRENTE É O ESTADO DE QUEM
	# SAIU DO PORTAL. SEM ISSO, O INSTANTÂNEO CONTINUAVA SENDO O DO COMEÇO DA
	# FLORESTA, E MORRER NA FASE SEGUINTE (O PARKOUR) DEVOLVIA AS POÇÕES E
	# APAGAVA OS GATOS SALVOS, COMO SE A FLORESTA NUNCA TIVESSE ACONTECIDO.
	marcar_inicio_do_trecho()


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

## FOTOGRAFA O ESTADO ATUAL. MORRER DEPOIS DISSO VOLTA PRA ESTA FOTO.
## CHAMADO PELO PORTAL (NO _ready E AO ATRAVESSAR) E PELA SAÍDA DAS CENAS SEM
## PORTAL (level_end.gd), COMO A SAÍDA DO ACAMPAMENTO.
func marcar_inicio_do_trecho() -> void:
	# duplicate() E NÃO A REFERÊNCIA DIRETA: Dictionary E Array SÃO PASSADOS
	# POR REFERÊNCIA EM GDSCRIPT. SEM A CÓPIA, ABRIR UM BAÚ DEPOIS DO
	# INSTANTÂNEO ALTERARIA O PRÓPRIO INSTANTÂNEO.
	_inicio_do_trecho = {
		"pocoes": pocoes,
		"latas": latas,
		"escudos": escudos,
		"recebeu_presente": recebeu_presente,
		"fogueiras_concluidas": fogueiras_concluidas.duplicate(),
		"baus": baus.duplicate(),
		"salvos_ids": salvos_ids.duplicate(),
	}

func resetar_trecho() -> void:
	# NADA MARCADO AINDA (A ABERTURA, ANTES DO PRIMEIRO PORTAL): NÃO HÁ O QUE
	# RESTAURAR. DEPOIS DO PRIMEIRO PORTAL SEMPRE HÁ, VER confirmar_trecho().
	if _inicio_do_trecho.is_empty():
		return

	pocoes = _inicio_do_trecho["pocoes"]
	# get() COM VALOR PADRÃO: UM INSTANTÂNEO FEITO ANTES DESTES CAMPOS EXISTIREM
	# NÃO OS TERIA, E O JOGO PARARIA COM ERRO DE CHAVE INEXISTENTE.
	latas = _inicio_do_trecho.get("latas", 0)
	escudos = _inicio_do_trecho.get("escudos", 0)
	recebeu_presente = _inicio_do_trecho.get("recebeu_presente", false)
	fogueiras_concluidas.assign(_inicio_do_trecho.get("fogueiras_concluidas", []))
	baus = _inicio_do_trecho["baus"].duplicate()
	# assign() COPIA O CONTEÚDO SEM DEPENDER DA CHECAGEM DE TIPO EM TEMPO
	# DE EXECUÇÃO -- salvos_ids É Array[String] E O DICIONÁRIO GUARDA Variant.
	salvos_ids.assign(_inicio_do_trecho["salvos_ids"])

	gatinhos_no_portal = 0

	pocoes_mudaram.emit(pocoes)
	latas_mudaram.emit(latas)
	escudos_mudaram.emit(escudos)
	gatinhos_mudaram.emit(gatinhos_no_portal, total_do_trecho)

# ──────────────────────────────────────────────── reinício

func resetar() -> void:
	pocoes = POCOES_INICIAIS
	latas = 0
	escudos = 0
	recebeu_presente = false
	fogueiras_concluidas.clear()
	baus.clear()
	falou_com_iris = false
	encontros.clear()
	salvos_ids.clear()
	deixados.clear()
	gatinhos_no_portal = 0
	total_do_trecho = 0
	_inicio_do_trecho.clear()
	pocoes_mudaram.emit(pocoes)
	latas_mudaram.emit(latas)
	escudos_mudaram.emit(escudos)
