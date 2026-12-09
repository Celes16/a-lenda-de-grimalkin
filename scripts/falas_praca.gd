class_name FalasPraca
extends RefCounted
# FALAS DA PRAÇA DA IGREJA: O REENCONTRO DE TODOS OS GATOS SALVOS ANTES DO
# CASTELO.
#
# A CENA TEM DUAS PARTES, COM A FESTA NO MEIO:
#   REUNIAO  -> OS GATOS RECEBEM O GRIMALKIN E AGRADECEM;
#   (FESTA: OS GATOS PULAM, OS LAMPIÕES ACENDEM, OS ESTANDARTES DO VERMIS CAEM)
#   DEPOIS   -> APOIO PRA SUBIDA AO CASTELO.
# DEPOIS DISSO O JOGADOR PODE FALAR COM CADA GATO (CAMPO "praca" DE CADA
# PERSONAGEM ABAIXO).
#
# QUEM FALA CADA LINHA ("quem"):
#   "grimalkin", "narracao"
#   UM ID ("floresta_gato_04")  -> SÓ APARECE SE ESSE GATO ESTIVER NA PRAÇA
#   UMA LISTA DE IDS            -> FALA O PRIMEIRO DA LISTA QUE ESTIVER NA
#                                  PRAÇA; SE NENHUM ESTIVER, FALA O PRIMEIRO
#                                  GATO DA PRAÇA. ASSIM A LINHA NUNCA SOME.
# CONDIÇÕES OPCIONAIS:
#   "se_ausente": id            -> SÓ SE ESSE GATO NÃO ESTIVER NA PRAÇA
#   "se_qtd": "um" | "varios"   -> PELO NÚMERO DE GATOS NA PRAÇA
# {n} NO TEXTO VIRA O NÚMERO DE GATOS POR EXTENSO.

const REUNIAO := [
	{"quem": "narracao", "se_qtd": "varios", "texto": "Na frente da igreja, os gatos que o Grimalkin trouxe de volta estão reunidos. São {n}. Todos olham para a rua ao mesmo tempo."},
	{"quem": "narracao", "se_qtd": "um", "texto": "Na frente da igreja há um gato sozinho, sentado no degrau. Ele levanta a cabeça quando ouve passos."},
	{"quem": ["floresta_gato_02", "floresta_gato_05", "vilarejo_gato_03", "floresta_gato_01"], "texto": "É ele. O Grimalkin chegou!"},
	{"quem": ["floresta_gato_05", "vilarejo_gato_04", "floresta_gato_01"], "se_qtd": "varios", "texto": "A gente combinou de esperar aqui. Foi nesta praça que o rato tirou tudo da vila. É aqui que a vila começa de novo."},
	{"quem": ["floresta_gato_05", "vilarejo_gato_04", "floresta_gato_01"], "se_qtd": "um", "texto": "Os outros ainda dormem. Mas eu queria que alguém estivesse aqui quando você passasse."},
	{"quem": "vilarejo_gato_04", "texto": "Escrevi o nome de cada um que voltou. A lista é sua também."},
	{"quem": ["floresta_gato_03", "floresta2_gato_02", "vilarejo_gato_02"], "se_qtd": "varios", "texto": "Cada gato desta praça sabe o próprio nome de novo por sua causa. Obrigado, Grimalkin."},
	{"quem": "grimalkin", "texto": "Eu só trouxe vocês de volta. O que vem agora é de vocês."},
	{"quem": ["floresta_gato_04", "floresta2_gato_04", "vilarejo_gato_03"], "texto": "Então deixa a gente começar agora mesmo."},
]

const DEPOIS := [
	{"quem": "vilarejo_gato_03", "texto": "Pronto. Os lampiões da praça estão acesos, e quem acendeu fui eu."},
	{"quem": "narracao", "se_ausente": "vilarejo_gato_03", "texto": "Os lampiões da praça se acendem um por um. Ninguém pediu licença para isso."},
	{"quem": "narracao", "texto": "Os estandartes do rato vão ao chão."},
	{"quem": "floresta_gato_04", "texto": "Duas cordas só, mas hoje dá para tocar."},
	{"quem": ["floresta_gato_02", "floresta2_gato_01", "floresta_gato_01"], "texto": "Grimalkin, seja o que for que estiver esperando lá em cima, você não sobe sozinho. Nós vamos com você até onde der."},
	{"quem": ["floresta2_gato_03", "floresta_gato_03"], "texto": "A janela verde ainda está acesa. Vá. A gente fica de olho daqui de baixo."},
	{"quem": ["floresta2_gato_04", "vilarejo_gato_01", "floresta_gato_05"], "texto": "E quando você voltar, vai ter peixe para todo mundo. Peixe fresco, não de lata."},
	{"quem": "narracao", "texto": "Pela primeira vez em muito tempo, a vila faz barulho. Um povo com memória volta a ter vida."},
	{"quem": "grimalkin", "texto": "Eu volto. Prometo."},
]

## NINGUÉM FOI SALVO: A PRAÇA ESTÁ VAZIA E O GRIMALKIN SEGUE SOZINHO.
const SEM_GATOS := [
	{"quem": "narracao", "texto": "A praça da igreja está vazia. Os lampiões estão apagados e as portas, pregadas com tábuas."},
	{"quem": "narracao", "texto": "No alto da serra, a janela verde do castelo continua acesa."},
	{"quem": "grimalkin", "texto": "Ainda dá tempo. Se eu chegar ao caldeirão, ninguém mais precisa dormir."},
]

## FALAS DE CADA GATO DEPOIS DA FESTA (TECLA E PERTO DELE).
## "praca": A PRIMEIRA CONVERSA. "praca_repetir": AS SEGUINTES.
const POR_GATO := {
	"floresta_gato_01": {
		"praca": [
			{"texto": "Plantei erva-prata no canteiro da igreja. Quando você voltar, já vai ter folha para outro antídoto."},
			{"texto": "Não precisa resolver tudo de uma vez lá em cima. Um passo de cada vez já trouxe a gente até aqui."},
		],
		"praca_repetir": [{"texto": "A erva-prata pega rápido nesta terra. Bom sinal."}],
	},
	"floresta_gato_02": {
		"praca": [
			{"texto": "Acendi o forno da padaria de novo. O primeiro pão que sair é seu."},
			{"se_presente": "floresta_gato_03", "texto": "O Cinza já está sovando a massa. Ele disse que você merece o pão mais bonito."},
		],
		"praca_repetir": [{"texto": "Volte com fome."}],
	},
	"floresta_gato_03": {
		"praca": [
			{"texto": "Eu vi a corte inteira beber daquele caldeirão. Você é o primeiro que eu vejo subir para acabar com ele."},
			{"texto": "Isso é coragem. A gente lembra de quem tem coragem."},
		],
		"praca_repetir": [{"texto": "Lá em cima, confie no que você sabe. Já deu certo até aqui."}],
	},
	"floresta_gato_04": {
		"praca": [
			{"texto": "Estou fazendo uma música sobre você. Já tem começo e meio."},
			{"texto": "O final eu deixo com você. Volte para me contar como termina."},
		],
		"praca_repetir": [{"texto": "Uma corda a mais e eu toco a música inteira."}],
	},
	"floresta_gato_05": {
		"praca": [
			{"texto": "Fechei o poço da praça com tábuas. Ninguém mais bebe nada que venha do castelo."},
			{"texto": "Agora quem decide o que a vila bebe é a vila."},
		],
		"praca_repetir": [{"texto": "Água da chuva, de agora em diante. Só água da chuva."}],
	},
	"floresta2_gato_01": {
		"praca": [
			{"texto": "Desmontei um robô inteiro para pegar o meu cobre de volta."},
			{"texto": "Vou tecer uma capa com ele. Quando você voltar, ela é sua."},
		],
		"praca_repetir": [{"texto": "O nó das máquinas desfaz, sabia? Só precisa de paciência."}],
	},
	"floresta2_gato_02": {
		"praca": [
			{"texto": "Se encontrar os sinos da torre lá em cima, traga um pedaço."},
			{"texto": "Eu derreto de volta em sino. A vila precisa ouvir a hora certa de novo."},
		],
		"praca_repetir": [{"texto": "Bata forte. Tudo que o rato fez de metal amassa."}],
	},
	"floresta2_gato_03": {
		"praca": [
			{"texto": "Subi no telhado da igreja para ver o castelo. A luz verde está piscando mais rápido desde que você chegou."},
			{"texto": "Ele sabe que você está vindo. E está com medo."},
		],
		"praca_repetir": [{"texto": "Ele vê tudo lá de cima. Mas daqui de baixo a gente também vê você."}],
	},
	"floresta2_gato_04": {
		"praca": [
			{"texto": "Quando isso acabar, eu volto a pescar no rio. Para todo mundo, sem lata e sem dono."},
			{"texto": "Você vai ser o primeiro da fila."},
		],
		"praca_repetir": [{"texto": "Guarde as latas para lá em cima. Aqui embaixo a gente se vira."}],
	},
	"vilarejo_gato_01": {
		"praca": [
			{"texto": "Estou abrindo os barris do rato e jogando o soro na sarjeta. Um por um."},
			{"texto": "Fui eu que fechei cada um. Nada mais justo do que ser eu a abrir."},
		],
		"praca_repetir": [{"texto": "Faltam poucos barris. Quando você voltar, não vai sobrar nenhum."}],
	},
	"vilarejo_gato_02": {
		"praca": [
			{"texto": "Vou tirar as engrenagens do moinho e pôr as pedras de volta."},
			{"texto": "Pode demorar, mas o moinho vai moer trigo de novo. Vai ter farinha para o Pêssego."},
		],
		"praca_repetir": [{"texto": "Ainda tem farinha no meu pelo. Agora eu nem me importo."}],
	},
	"vilarejo_gato_03": {
		"praca": [
			{"texto": "Acendi os lampiões sem pedir licença a ninguém. Faz bem, fazer isso."},
			{"texto": "Vou deixar todos acesos até você voltar. Assim você acha o caminho."},
		],
		"praca_repetir": [{"texto": "Nenhum lampião apaga esta noite."}],
	},
	"vilarejo_gato_04": {
		"praca": [
			{"texto": "Vou escrever tudo o que aconteceu, do caldeirão até esta praça."},
			{"texto": "Se alguém tentar fazer isso de novo, a vila vai lembrar. E vai lembrar de você."},
		],
		"praca_repetir": [{"texto": "Seu nome é o primeiro da lista. Achei justo."}],
	},
}

## GATO SEM FALA PRÓPRIA AQUI (ID DESCONHECIDO).
const GENERICO := {
	"praca": [{"texto": "Obrigado por me trazer de volta. Boa sorte lá em cima."}],
	"praca_repetir": [{"texto": "A gente espera você aqui."}],
}


static func falas_do_gato(id: String) -> Dictionary:
	return POR_GATO.get(id, GENERICO)
