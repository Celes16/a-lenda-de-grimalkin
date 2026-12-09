class_name FalasFogueira
extends RefCounted
# FALAS DOS GATOS SALVOS NA FOGUEIRA.
#
# CADA PERSONAGEM TEM:
#   id      -> O MESMO "Id" DO ZUMBI NA FLORESTA (Inspetor, grupo Identidade)
#   nome    -> O QUE APARECE NA CAIXA DE DIÁLOGO
#   sprite  -> FOLHA COM DOIS QUADROS DE 16 PX: OLHOS ABERTOS E PISCANDO
#   folha_curado -> AS ANIMAÇÕES DELE NA FLORESTA, DEPOIS DA CURA (gato_salvo.gd)
#   folha_zumbi  -> AS ANIMAÇÕES DELE ANTES DA CURA, COMO ZUMBI (gato_zumbi.gd)
#   falas   -> A PRIMEIRA CONVERSA
#   falas_reencontro -> A PRIMEIRA CONVERSA NO SEGUNDO ACAMPAMENTO (SÓ QUEM JÁ
#                       ESTEVE NO PRIMEIRO; SEM ELA, VALE "falas")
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
		"folha_zumbi": "res://sprites/zumbis/tomil_zumbi.png",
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
		"falas_reencontro": [
			{"quem": "narracao", "texto": "Tomil plantou erva-prata num caixote, perto do fogo."},
			{"texto": "Voltei a plantar. Pouca coisa, mas já dá cheiro."},
			{"se_presente": "floresta2_gato_04", "texto": "A Salva trouxe peixe. Fazia tempo que eu não comia nada que não viesse de lata."},
			{"texto": "Cada um que você traz conta um pedaço do que o rato fez. Juntando tudo, já dá para entender o plano dele."},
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
		"folha_zumbi": "res://sprites/zumbis/pessego_zumbi.png",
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
		"falas_reencontro": [
			{"se_presente": "floresta_gato_03", "texto": "O Cinza e eu fizemos pão na pedra da fogueira. Ficou torto, mas é pão."},
			{"se_ausente": "floresta_gato_03", "texto": "O Cinza ainda não apareceu. Mas cada gato novo que chega me dá mais esperança."},
			{"texto": "Guardei um pedaço para você. Coma antes de subir."},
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
		"folha_zumbi": "res://sprites/zumbis/cinza_zumbi.png",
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
		"falas_reencontro": [
			{"se_presente": "floresta_gato_02", "texto": "Meu irmão não parou de falar desde que você foi embora. Agora fala de você."},
			{"se_ausente": "floresta_gato_02", "texto": "Fiquei acordado esperando. O Pêssego ainda não veio."},
			{"texto": "Os guardas da corte foram os primeiros a beber. Se ainda estiverem no portão, vão estar no seu caminho."},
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
		"folha_zumbi": "res://sprites/zumbis/bardo_zumbi.png",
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
		"falas_reencontro": [
			{"quem": "narracao", "texto": "O alaúde do Bardo tem duas cordas agora."},
			{"se_presente": "floresta2_gato_01", "texto": "A Malva me deu o fio. Disse que foi o último que não virou máquina."},
			{"texto": "Duas cordas não fazem uma música inteira. Mas fazem um começo."},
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
		"folha_zumbi": "res://sprites/zumbis/junco_zumbi.png",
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
		"falas_reencontro": [
			{"texto": "Contei os barris que subiram a serra. Eram mais do que a vila inteira bebeu."},
			{"quem": "grimalkin", "texto": "Então ele está fazendo mais."},
			{"texto": "Ou guardando. De um jeito ou de outro, os barris estão no castelo."},
		],
		"repetir": [
			{"texto": "Não beba a água da floresta. Não sei até onde ela chegou."},
		],
	},
	# ── FLORESTA 2 (DEPOIS DO PARKOUR). AINDA NÃO APARECEM EM NENHUMA FOGUEIRA:
	# O ACAMPAMENTO QUE EXISTE HOJE VEM ANTES DESTA FLORESTA. AS FALAS JÁ FICAM
	# PRONTAS PRA PRÓXIMA PARADA DE DESCANSO.
	{
		"id": "floresta2_gato_01",
		"nome": "Malva",
		"sprite": "res://sprites/acampamento/gatos/malva.png",
		"folha_curado": "res://sprites/acampamento/gatos/malva_curado.png",
		"folha_zumbi": "res://sprites/zumbis/malva_zumbi.png",
		"falas": [
			{"quem": "narracao", "texto": "Malva puxa um fio solto da própria manga e enrola no dedo."},
			{"texto": "Eu tecia as lonas das carroças da vila. As que levaram os barris para o poço."},
			{"texto": "Depois o rato mandou trocar a lã por fio de cobre. Meu tear não parava nem de noite."},
			{"quem": "grimalkin", "texto": "Fio de cobre para quê?"},
			{"texto": "Para as máquinas. Vi a primeira subir do moinho velho, zumbindo, com uma luz vermelha embaixo."},
			{"texto": "Quem trabalhava no tear já tinha bebido. Ninguém reclamava. Ninguém parava."},
			{"texto": "Se as máquinas têm o meu fio, eu queria pelo menos saber desfazer o nó."},
		],
		"repetir": [
			{"texto": "Ainda sinto o cobre nas unhas."},
		],
	},
	{
		"id": "floresta2_gato_02",
		"nome": "Brasa",
		"sprite": "res://sprites/acampamento/gatos/brasa.png",
		"folha_curado": "res://sprites/acampamento/gatos/brasa_curado.png",
		"folha_zumbi": "res://sprites/zumbis/brasa_zumbi.png",
		"falas": [
			{"texto": "Eu era a ferreira da estrada do castelo. Ferradura, dobradiça, prego."},
			{"texto": "Um dia chegaram os sinos da torre numa carroça, para derreter. Ordem do rato."},
			{"texto": "Virou chapa. A chapa virou robô. Eu batia o martelo e não conseguia parar."},
			{"quem": "grimalkin", "texto": "Os robôs atiravam nos gatos que eu levava até o portal."},
			{"texto": "Eles miram em quem anda sozinho. Foi para isso que o rato fez eles: vigiar quem foge."},
			{"texto": "Se você estiver do lado, a mira vai para você. Eles sempre escolhem o maior."},
			{"se_faltam": "varios", "texto": "Faltam {faltam} pelo caminho. Não deixe nenhum andar sozinho na frente das chapas."},
			{"se_faltam": "um", "texto": "Falta um pelo caminho. Não deixe ele andar sozinho na frente das chapas."},
		],
		"repetir": [
			{"texto": "O som do sino derretendo. É disso que eu lembro quando fecho os olhos."},
		],
	},
	{
		"id": "floresta2_gato_03",
		"nome": "Fuligem",
		"sprite": "res://sprites/acampamento/gatos/fuligem.png",
		"folha_curado": "res://sprites/acampamento/gatos/fuligem_curado.png",
		"folha_zumbi": "res://sprites/zumbis/fuligem_zumbi.png",
		"falas": [
			{"quem": "narracao", "texto": "Fuligem limpa o focinho com a pata e só espalha mais preto."},
			{"texto": "Eu limpava chaminé. Do telhado dá para ver a vila inteira e o castelo lá em cima."},
			{"texto": "Toda noite tinha uma janela acesa na torre do castelo. Verde. Nunca apagava."},
			{"texto": "Depois que a vila bebeu, as carroças começaram a subir a serra cheias de latas."},
			{"quem": "grimalkin", "texto": "Latas de salmão."},
			{"texto": "Isso. Subiam cheias e desciam com gatos. Gatos do soro, olhando para a frente."},
			{"texto": "A janela verde fica no último andar. Se for subir, vá por fora. Por dentro ele vê você chegando."},
		],
		"repetir": [
			{"texto": "Do telhado eu via tudo. Agora eu só queria ver o céu limpo de novo."},
		],
	},
	{
		"id": "floresta2_gato_04",
		"nome": "Salva",
		"sprite": "res://sprites/acampamento/gatos/salva.png",
		"folha_curado": "res://sprites/acampamento/gatos/salva_curado.png",
		"folha_zumbi": "res://sprites/zumbis/salva_zumbi.png",
		"falas": [
			{"texto": "Você estava comendo do meu salmão, não estava? Eu senti o cheiro."},
			{"quem": "grimalkin", "texto": "Achei as latas pela floresta."},
			{"texto": "Eu pescava no rio da serra. O rato comprou o rio inteiro numa estação."},
			{"texto": "O soro dá uma fome que não passa. E quem bebeu só aceita uma coisa: salmão."},
			{"texto": "Então ele enlatou tudo. Com a lata na mão, os gatos do soro vão aonde ele manda."},
			{"texto": "Fico feliz que pelo menos algumas foram parar na sua boca."},
			{"se_faltam": "nenhum", "texto": "Ninguém ficou para trás. Hoje eu pescaria para todo mundo."},
		],
		"repetir": [
			{"texto": "Se sobrar uma lata, guarde. A próxima subida é longa."},
		],
	},
	# ── VILAREJO (DEPOIS DO SEGUNDO PARKOUR). AS FALAS FICAM PRONTAS PRA
	# PRÓXIMA FOGUEIRA, QUE AINDA NÃO EXISTE.
	{
		"id": "vilarejo_gato_01",
		"nome": "Ameixa",
		"sprite": "res://sprites/acampamento/gatos/ameixa.png",
		"folha_curado": "res://sprites/acampamento/gatos/ameixa_curado.png",
		"folha_zumbi": "res://sprites/zumbis/ameixa_zumbi.png",
		"falas": [
			{"quem": "narracao", "texto": "Ameixa passa a pata nas unhas, cheias de farpas."},
			{"texto": "Eu era a tanoeira da vila. Fazia barril, balde, tina."},
			{"texto": "O rato encomendou cem barris de uma vez. Pagou adiantado, em moeda do castelo."},
			{"quem": "grimalkin", "texto": "Os barris que desceram para o poço."},
			{"texto": "Eu não sabia o que ia dentro. Mas fui eu que fechei cada um."},
		],
		"repetir": [
			{"texto": "Se eu fizer barril de novo, vai ser só para água da chuva."},
		],
	},
	{
		"id": "vilarejo_gato_02",
		"nome": "Trigo",
		"sprite": "res://sprites/acampamento/gatos/trigo.png",
		"folha_curado": "res://sprites/acampamento/gatos/trigo_curado.png",
		"folha_zumbi": "res://sprites/zumbis/trigo_zumbi.png",
		"falas": [
			{"texto": "O moinho era meu. Depois que a vila bebeu, os ratos de braço de ferro tomaram ele."},
			{"texto": "Tiraram as pedras e puseram engrenagens. Agora o moinho faz peças para as máquinas."},
			{"se_presente": "floresta2_gato_01", "texto": "A Malva sabe. O fio de cobre dela ia para lá."},
			{"texto": "Quando o vento vem do castelo, dá para ouvir o barulho daqui."},
		],
		"repetir": [
			{"texto": "Ainda tenho farinha no pelo. Não sai de jeito nenhum."},
		],
	},
	{
		"id": "vilarejo_gato_03",
		"nome": "Lume",
		"sprite": "res://sprites/acampamento/gatos/lume.png",
		"folha_curado": "res://sprites/acampamento/gatos/lume_curado.png",
		"folha_zumbi": "res://sprites/zumbis/lume_zumbi.png",
		"falas": [
			{"texto": "Eu acendia os lampiões da rua toda noite. Desde o soro, quem acende são os ratos."},
			{"texto": "Eles não precisam da luz. Precisam que ninguém ande no escuro sem ser visto."},
			{"quem": "grimalkin", "texto": "Os ratos de metal vigiam a vila."},
			{"texto": "Vigiam o caminho do castelo. A vila é só a porta."},
		],
		"repetir": [
			{"texto": "Amanhã quero acender um lampião só para mim."},
		],
	},
	{
		"id": "vilarejo_gato_04",
		"nome": "Nanquim",
		"sprite": "res://sprites/acampamento/gatos/nanquim.png",
		"folha_curado": "res://sprites/acampamento/gatos/nanquim_curado.png",
		"folha_zumbi": "res://sprites/zumbis/nanquim_zumbi.png",
		"falas": [
			{"texto": "Eu escrevia as cartas da vila. Guardei uma cópia de tudo o que o castelo mandou."},
			{"texto": "A última ordem dizia: todos os gatos no portão norte, ao anoitecer."},
			{"texto": "Assinada pela corte. Mas a letra era a do rato."},
			{"quem": "grimalkin", "texto": "Onde estão essas cartas?"},
			{"texto": "Na minha mesa, embaixo do tinteiro. Se a casa ainda estiver de pé."},
		],
		"repetir": [
			{"texto": "Tenho tinta nas patas até hoje. Combina com o resto de mim."},
		],
	},
]


# ──────────────────────────────────────────────── ajuda das fogueiras
#
# UM DOS GATOS DA FOGUEIRA ENSINA AS DUAS TECLAS NOVAS E ENTREGA O AMULETO
# DO ESCUDO. QUEM FAZ ISSO É O PRIMEIRO PRESENTE DESTA ORDEM; TOMIL VEM
# PRIMEIRO PORQUE É O ERVEIRO E CONHECIA OS ALQUIMISTAS.
# PLACEHOLDERS: {I} E {K} VIRAM A TECLA DE CADA AÇÃO (LIDA DO MAPA DE
# ENTRADA), E {nome} VIRA O NOME DE QUEM ESTÁ FALANDO.
const ORDEM_MENTOR := [
	"floresta_gato_01", "floresta_gato_05", "floresta_gato_04",
	"floresta_gato_02", "floresta_gato_03",
]

## FALAS DO PRESENTE, DITAS PELO MENTOR DEPOIS DAS FALAS NORMAIS DELE.
const PRESENTE := [
	{"texto": "Antes de você ir. Depois da serra, a trilha é das máquinas do rato: drones e robôs que atiram luz."},
	{"texto": "Os gatos do soro que vigiam a próxima floresta comem salmão de lata. Sempre sobra alguma pelo caminho."},
	{"texto": "Se estiver ferido, aperte {I} e coma uma. Só não dá para carregar mais de três."},
	{"quem": "narracao", "texto": "{nome} empurra um amuleto de vidro para perto do Grimalkin. Dentro dele, uma luz verde-água se mexe devagar."},
	{"texto": "Era dos alquimistas. Aperte {K} e ele abre uma bolha em volta de você."},
	{"texto": "A luz dos robôs não atravessa. Só a luz: gato do soro e espinho machucam do mesmo jeito."},
	{"texto": "Quem estiver junto de você fica protegido também. A luz dá para quatro bolhas, e cada uma dura pouco."},
	{"texto": "Depois de cada bolha o vidro esvazia e leva um tempo para encher de novo. Fique de olho nele."},
	{"quem": "grimalkin", "texto": "Vou guardar para quando estiver levando alguém até o portal."},
]

## O QUE O MENTOR DIZ NAS CONVERSAS SEGUINTES, DEPOIS DO "repetir" DELE.
const LEMBRETE := [
	{"texto": "Salmão no {I}, bolha no {K}. E fique perto de quem estiver levando."},
]

## SEM NENHUM GATO NA FOGUEIRA NÃO HÁ QUEM ENSINE: O GRIMALKIN ENCONTRA O
## AMULETO E UM BILHETE DOS ALQUIMISTAS AO CHEGAR PERTO DO FOGO.
const PRESENTE_SEM_GATOS := [
	{"quem": "narracao", "texto": "Ao lado da fogueira há um amuleto de vidro e uma lata de salmão vazia, com um bilhete preso embaixo."},
	{"quem": "narracao", "texto": "\"Os gatos do soro da próxima floresta comem salmão de lata, e sempre sobra alguma pelo caminho. Aperte {I} para comer uma. Não dá para levar mais de três.\""},
	{"quem": "narracao", "texto": "\"O amuleto abre uma bolha que segura a luz dos robôs. Aperte {K}. Protege quem estiver perto. A luz dá para quatro vezes, e o vidro leva um tempo para encher entre uma e outra.\""},
	{"quem": "narracao", "texto": "\"Os alquimistas.\""},
	{"quem": "grimalkin", "texto": "Quatro vezes. Vou guardar para quem precisar."},
]

## O GRIMALKIN TENTOU SAIR SEM O AMULETO.
const CHAMADO := [
	{"texto": "Grimalkin, espere! Venha aqui antes de partir."},
]
const CHAMADO_SEM_GATOS := [
	{"quem": "narracao", "texto": "Uma luz verde-água pisca perto da fogueira."},
]


# ──────────────────────────────────────────────── segundo acampamento
#
# REENCONTRO ANTES DO CASTELO: TODOS OS GATOS SALVOS NAS DUAS FLORESTAS. UM
# DELES AVISA DO CASTELO E OUTRO ENCHE DE NOVO O AMULETO E DÁ TRÊS LATAS.
# OS GATOS DA PRIMEIRA FLORESTA, QUE JÁ CONVERSARAM NA PRIMEIRA FOGUEIRA,
# USAM "falas_reencontro". OS DA FLORESTA 2 FALAM PELA PRIMEIRA VEZ AQUI.

## QUEM AVISA DO CASTELO: O FULIGEM VEM PRIMEIRO PORQUE FOI ELE QUE VIU A
## JANELA VERDE DO TELHADO.
const ORDEM_AVISO := [
	"floresta2_gato_03", "floresta_gato_03", "floresta_gato_05", "floresta2_gato_02",
	"floresta_gato_04", "floresta2_gato_01", "floresta_gato_02", "floresta_gato_01", "floresta2_gato_04",
]
## QUEM DÁ OS ITENS: A SALVA VEM PRIMEIRO PORQUE AS LATAS SÃO DO RIO DELA.
const ORDEM_MENTOR_2 := [
	"floresta2_gato_04", "floresta_gato_01", "floresta_gato_05", "floresta_gato_04",
	"floresta_gato_02", "floresta_gato_03", "floresta2_gato_01", "floresta2_gato_02", "floresta2_gato_03",
]

const AVISO_CASTELO := [
	{"texto": "Grimalkin. Daqui já dá para ver o castelo."},
	{"quem": "narracao", "texto": "{nome} aponta para a serra. No alto da torre, a janela verde continua acesa."},
	{"texto": "Tome cuidado lá em cima. O castelo pode ser bem perigoso."},
	{"texto": "Os corredores estão cheios de gatos do soro, e as máquinas do rato vigiam as escadas."},
	{"texto": "Se o caldeirão ainda existe, está perto daquela janela."},
	{"quem": "grimalkin", "texto": "Vou tomar cuidado. E vou trazer o resto de vocês."},
]

const PRESENTE_2 := [
	{"texto": "Antes de subir, pegue isto de volta."},
	{"quem": "narracao", "texto": "{nome} encosta o amuleto do Grimalkin nas brasas. A luz verde-água volta a encher o vidro."},
	{"texto": "Quatro bolhas de novo. Aperte {K} quando precisar."},
	{"texto": "E três latas de salmão. Aperte {I} para comer uma quando estiver ferido."},
	{"quem": "grimalkin", "texto": "Obrigado. Vou precisar."},
]

const LEMBRETE_2 := [
	{"texto": "Salmão no {I}, bolha no {K}. E volte inteiro."},
]

## NINGUÉM SALVO NAS DUAS FLORESTAS: O ACAMPAMENTO ESTÁ VAZIO.
const SEM_GATOS_2 := [
	{"quem": "narracao", "texto": "O acampamento está vazio. Perto do fogo há três latas de salmão e um bilhete."},
	{"quem": "narracao", "texto": "\"O amuleto se enche de novo nas brasas. Daqui se vê o castelo: tome cuidado, ele é bem mais perigoso que a floresta. Os alquimistas.\""},
	{"quem": "narracao", "texto": "O Grimalkin encosta o amuleto no fogo. A luz verde-água volta a encher o vidro."},
	{"quem": "grimalkin", "texto": "Salmão no {I}, bolha no {K}. Vou tomar cuidado."},
]


## TUDO O QUE MUDA DE UMA FOGUEIRA PRA OUTRA. visita 1: DEPOIS DA FLORESTA.
## visita 2: REENCONTRO ANTES DO CASTELO.
static func roteiro(visita: int) -> Dictionary:
	if visita == 2:
		return {
			"falas": "falas_reencontro", "presente": PRESENTE_2, "lembrete": LEMBRETE_2,
			"sem_gatos": SEM_GATOS_2, "ordem_presente": ORDEM_MENTOR_2,
			"aviso": AVISO_CASTELO, "ordem_aviso": ORDEM_AVISO,
			"escudos": 4, "latas": 3,
		}
	return {
		"falas": "falas", "presente": PRESENTE, "lembrete": LEMBRETE,
		"sem_gatos": PRESENTE_SEM_GATOS, "ordem_presente": ORDEM_MENTOR,
		"aviso": [], "ordem_aviso": [],
		"escudos": Estado.ESCUDOS_DO_PRESENTE, "latas": 0,
	}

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


## O PERSONAGEM COM ESTE ID EXATO, OU {} SE NÃO HOUVER. O ZUMBI USA ISTO NO
## _ready PRA ESCOLHER A APARÊNCIA: SÓ UM ID CONHECIDO JÁ SABE QUEM ELE É ANTES
## DA CURA.
static func personagem_por_id(id: String) -> Dictionary:
	for p in PERSONAGENS:
		if p["id"] == id:
			return p
	return {}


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
