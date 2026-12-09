class_name FalasFogueira
extends RefCounted
# FALAS DOS GATOS SALVOS NA FOGUEIRA.
#
# CADA PERSONAGEM TEM:
#   id      -> O MESMO "Id" DO ZUMBI NA FLORESTA (Inspetor, grupo Identidade)
#   nome    -> O QUE APARECE NA CAIXA DE DIÁLOGO
#   sprite  -> FOLHA COM DOIS QUADROS DE 16 PX: OLHOS ABERTOS E PISCANDO
#   folha_curado -> AS ANIMAÇÕES DELE NA FLORESTA, DEPOIS DA CURA (gato_salvo.gd)
#   falas   -> A PRIMEIRA CONVERSA
#   repetir -> O QUE ELE DIZ QUANDO O JOGADOR VOLTA A FALAR COM ELE
#
# CADA LINHA PODE TER CONDIÇÕES. LINHA SEM CONDIÇÃO APARECE SEMPRE.
#   "quem": "gato" (PADRÃO), "grimalkin" OU "narracao"
#   "se_presente": id  -> SÓ SE ESSE GATO ESTIVER NA FOGUEIRA
#   "se_ausente": id   -> SÓ SE ESSE GATO NÃO ESTIVER NA FOGUEIRA
#   "se_faltam": "nenhum" | "um" | "varios" -> PELOS GATOS DEIXADOS PRA TRÁS
#   {faltam} NO TEXTO VIRA O NÚMERO POR EXTENSO ("dois", "três"...)
#
# É ASSIM QUE O GDD PEDE: PÊSSEGO E CINZA PERGUNTAM UM PELO OUTRO QUANDO SÓ
# UM FOI SALVO, E OS PRESENTES COMENTAM QUEM FALTOU.
#
# A ORDEM DA LISTA IMPORTA: ZUMBI SEM ID CONHECIDO (POR EXEMPLO, COM O ID
# AUTOMÁTICO "floresta/GatoZumbi3") RECEBE O PRIMEIRO PERSONAGEM AINDA LIVRE.
# ASSIM NENHUM GATO APARECE NA FOGUEIRA SEM FALA.

const PERSONAGENS: Array = [
	{
		"id": "floresta_gato_01",
		"nome": "Tomil",
		"sprite": "res://sprites/acampamento/gatos/tomil.png",
		"folha_curado": "res://sprites/acampamento/gatos/tomil_curado.png",
		"falas": [
			{"quem": "narracao", "texto": "Tomil cheira a própria pata, depois cheira de novo."},
			{"texto": "Esse gosto na boca é de erva-prata. Eu plantava isso."},
			{"texto": "A horta ficava atrás da torre dos alquimistas. Eu levava as folhas para eles toda manhã."},
			{"texto": "Na última semana pediram o dobro. Ninguém me disse para quê."},
			{"quem": "grimalkin", "texto": "Era para o antídoto. A poção que te trouxe de volta foi feita com elas."},
			{"texto": "Então eles já sabiam que alguma coisa ia dar errado."},
			{"texto": "Eu bebi água do poço da horta no fim de uma tarde. Depois disso, só lembro de acordar aqui."},
			{"se_faltam": "varios", "texto": "Contei quem está em volta do fogo. Faltam {faltam} da floresta."},
			{"se_faltam": "um", "texto": "Contei quem está em volta do fogo. Falta um da floresta."},
			{"se_faltam": "nenhum", "texto": "Contei quem está em volta do fogo. Ninguém da floresta ficou para trás."},
			{"texto": "Se encontrar mais baús dos alquimistas, abra todos. Cada frasco é um de nós."},
		],
		"repetir": [
			{"texto": "Ainda sinto o gosto da erva. Acho que é bom sinal."},
		],
	},
	{
		"id": "floresta_gato_02",
		"nome": "Pêssego",
		"sprite": "res://sprites/acampamento/gatos/pessego.png",
		"folha_curado": "res://sprites/acampamento/gatos/pessego_curado.png",
		"falas": [
			{"se_presente": "floresta_gato_03", "quem": "narracao", "texto": "Pêssego não tira os olhos do irmão, do outro lado do fogo."},
			{"se_presente": "floresta_gato_03", "texto": "O Cinza está aqui. Eu vi ele antes de ver você."},
			{"se_ausente": "floresta_gato_03", "texto": "Você viu um gato cinza na floresta? Do meu tamanho, com farinha no pelo."},
			{"se_ausente": "floresta_gato_03", "quem": "grimalkin", "texto": "Vi vários gatos lá. Nem todos eu consegui trazer."},
			{"se_ausente": "floresta_gato_03", "texto": "É o meu irmão, o Cinza. Se ele ainda estiver lá, vai estar perto da trilha. Ele nunca saía do caminho."},
			{"texto": "A gente tinha a padaria da praça. Eu assava de dia, ele sovava a massa de madrugada."},
			{"texto": "Quando a corte começou a brigar, as encomendas do castelo pararam."},
			{"texto": "Depois voltaram em dobro, para a festa do remédio novo."},
			{"texto": "Levamos os pães até o portão. Os guardas deram uma caneca para cada um, de agradecimento."},
			{"texto": "Foi a última coisa que eu lembro direito."},
		],
		"repetir": [
			{"se_presente": "floresta_gato_03", "texto": "Amanhã a gente faz pão de novo. Nem que seja na pedra da fogueira."},
			{"se_ausente": "floresta_gato_03", "texto": "Se encontrar o Cinza, diga que eu estou esperando."},
		],
	},
	{
		"id": "floresta_gato_03",
		"nome": "Cinza",
		"sprite": "res://sprites/acampamento/gatos/cinza.png",
		"folha_curado": "res://sprites/acampamento/gatos/cinza_curado.png",
		"falas": [
			{"se_presente": "floresta_gato_02", "quem": "narracao", "texto": "Cinza aponta para o irmão com o queixo."},
			{"se_presente": "floresta_gato_02", "texto": "O Pêssego fala por nós dois. Mas tem uma coisa que só eu vi."},
			{"se_ausente": "floresta_gato_02", "texto": "Meu irmão, o Pêssego, não está aqui."},
			{"se_ausente": "floresta_gato_02", "quem": "grimalkin", "texto": "Ainda há gatos na floresta."},
			{"se_ausente": "floresta_gato_02", "texto": "Então ele está lá. Sem saber o próprio nome."},
			{"texto": "Eu trabalhava de madrugada. Uma noite me mandaram levar pão ao salão da corte."},
			{"texto": "Estavam todos em fila, bebendo de um caldeirão. Até os que viviam brigando."},
			{"texto": "O rato estava do lado, anotando. Ele não bebeu nada."},
			{"quem": "grimalkin", "texto": "Vermis."},
			{"texto": "No dia seguinte ninguém da corte brigava. Também não falavam. Ficavam de pé, olhando para o portão."},
			{"texto": "Uma semana depois, o mesmo caldeirão desceu para a vila."},
		],
		"repetir": [
			{"se_presente": "floresta_gato_02", "texto": "Fique perto do fogo. A noite na floresta é longa."},
			{"se_ausente": "floresta_gato_02", "texto": "Se encontrar meu irmão, traga ele. Eu espero acordado."},
		],
	},
	{
		"id": "floresta_gato_04",
		"nome": "Bardo",
		"sprite": "res://sprites/acampamento/gatos/bardo.png",
		"folha_curado": "res://sprites/acampamento/gatos/bardo_curado.png",
		"falas": [
			{"quem": "narracao", "texto": "Bardo segura um alaúde sem cordas."},
			{"texto": "Eu tocava nas festas do castelo. As últimas não eram festas. Eram brigas com música no fundo."},
			{"texto": "Brigavam por terra, por imposto, por quem falava primeiro no salão."},
			{"texto": "Foi então que chamaram o rato. Vermis. Diziam que ele tinha remédio para tudo."},
			{"texto": "Uma noite eu achei a porta do laboratório dele aberta. Tinha um caldeirão e um cheiro doce."},
			{"texto": "Ele disse que era um calmante. Que ninguém mais ia brigar. Eu achei uma boa ideia."},
			{"quem": "grimalkin", "texto": "Ninguém mais brigou."},
			{"texto": "Ninguém mais fez nada. Nem cantar."},
			{"se_faltam": "varios", "texto": "Quando todos estiverem aqui, eu toco de novo. Ainda faltam {faltam}."},
			{"se_faltam": "um", "texto": "Quando o último chegar, eu toco de novo."},
			{"se_faltam": "nenhum", "texto": "Hoje eu tocaria, se tivesse cordas. Estão todos aqui."},
		],
		"repetir": [
			{"texto": "Se achar cordas pelo caminho, eu aceito."},
		],
	},
	{
		"id": "floresta_gato_05",
		"nome": "Junco",
		"sprite": "res://sprites/acampamento/gatos/junco.png",
		"folha_curado": "res://sprites/acampamento/gatos/junco_curado.png",
		"falas": [
			{"texto": "Eu cuidava do poço da praça. Tirava a água, trocava a corda, contava os baldes."},
			{"texto": "Depois que a corte ficou quieta, carroças do castelo começaram a trazer barris para o poço."},
			{"texto": "Diziam que era água limpa, mandada pelo rato, por causa da doença do ano anterior."},
			{"quem": "grimalkin", "texto": "E você bebeu."},
			{"texto": "Todo mundo bebeu. Fui eu que enchi os baldes. Servi a vila inteira."},
			{"quem": "narracao", "texto": "Junco fica em silêncio por um tempo."},
			{"texto": "Quem ainda não tinha bebido era atacado por quem já tinha. Em poucos dias não sobrou ninguém para atacar."},
			{"texto": "Quando chegar ao castelo, procure os barris. Se o rato ainda faz o Sossego, ainda manda descer."},
		],
		"repetir": [
			{"texto": "Não beba a água da floresta. Não sei até onde ela chegou."},
		],
	},
]

const EXTENSO := ["zero", "um", "dois", "três", "quatro", "cinco", "seis", "sete", "oito", "nove", "dez"]


## RECEBE OS IDS SALVOS (Estado.salvos_ids) E DEVOLVE OS PERSONAGENS NA MESMA
## ORDEM. ID CONHECIDO VIRA O PERSONAGEM DELE; ID DESCONHECIDO GANHA O
## PRIMEIRO PERSONAGEM QUE AINDA NÃO FOI USADO.
static func resolver(ids: Array) -> Array:
	var por_id := {}
	for p in PERSONAGENS:
		por_id[p["id"]] = p

	var usados := {}
	var resultado: Array = []
	for id in ids:
		if por_id.has(id) and not usados.has(id):
			resultado.append(por_id[id])
			usados[id] = true
		else:
			resultado.append(null)

	# SEGUNDA PASSADA SÓ DEPOIS DE MARCAR TODOS OS CONHECIDOS: SE FOSSE NA
	# MESMA PASSADA, UM DESCONHECIDO PODERIA PEGAR O PERSONAGEM DE UM
	# CONHECIDO QUE VEM DEPOIS NA LISTA.
	for i in resultado.size():
		if resultado[i] != null:
			continue
		for p in PERSONAGENS:
			if not usados.has(p["id"]):
				resultado[i] = p
				usados[p["id"]] = true
				break

	return resultado.filter(func(p): return p != null)


## CHAMADO PELO ZUMBI NA HORA DA CURA: DECIDE QUAL PERSONAGEM ELE VIRA.
## ID CONHECIDO (floresta_gato_01...) DEVOLVE O PERSONAGEM DELE. ID
## DESCONHECIDO GANHA O PRIMEIRO PERSONAGEM QUE NINGUÉM ESTÁ USANDO, CONTANDO
## OS QUE JÁ CHEGARAM AO PORTAL E OS QUE AINDA ESTÃO ANDANDO ATÉ ELE.
## DEVOLVE {} SE TODOS JÁ FORAM USADOS (MAIS ZUMBIS DO QUE PERSONAGENS).
##
## A ESCOLHA PRECISA ACONTECER AQUI, E NÃO SÓ NA FOGUEIRA: O GATO ANDA ATÉ O
## PORTAL JÁ COM A APARÊNCIA DO PERSONAGEM, ENTÃO A FOGUEIRA TEM QUE MOSTRAR
## O MESMO GATO QUE O JOGADOR VIU SER CURADO.
static func para_zumbi(id_zumbi: String, arvore: SceneTree) -> Dictionary:
	for p in PERSONAGENS:
		if p["id"] == id_zumbi:
			return p

	var usados := {}
	for s in Estado.salvos_ids:
		usados[s] = true
	for g in arvore.get_nodes_in_group("gato_salvo"):
		usados[g.id] = true

	for p in PERSONAGENS:
		if not usados.has(p["id"]):
			return p
	return {}


static func por_extenso(n: int) -> String:
	return EXTENSO[n] if n >= 0 and n < EXTENSO.size() else str(n)
