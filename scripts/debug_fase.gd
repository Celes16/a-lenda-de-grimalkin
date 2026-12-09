extends Node
# SÓ RODANDO PELO EDITOR: ENTREGA O AMULETO DO ACAMPAMENTO QUANDO A FASE É
# ABERTA DIRETO (F6), SEM PASSAR PELA FOGUEIRA. SEM ISSO NÃO DÁ PRA TESTAR O
# ESCUDO NA FLORESTA 2 SEM JOGAR O JOGO INTEIRO.
#
# PRECISA SER O PRIMEIRO FILHO DA CENA: O _ready DOS FILHOS RODA NA ORDEM DA
# ÁRVORE, E O PORTAL TIRA A FOTO DO ESTADO (PRA RETOMADA AO MORRER) NO _ready
# DELE. VINDO ANTES, A FOTO JÁ INCLUI O AMULETO.
#
# NO JOGO EXPORTADO NÃO FAZ NADA. JOGANDO A PARTIR DO MENU PELO EDITOR TAMBÉM
# NÃO MUDA NADA: QUEM CHEGA AQUI PELO CAMINHO NORMAL JÁ TEM O AMULETO.

## DESMARQUE PRA TESTAR A FASE COMO SE O GRIMALKIN NÃO TIVESSE O ESCUDO.
@export var dar_amuleto: bool = true


func _ready() -> void:
	if not OS.has_feature("editor") or not dar_amuleto:
		return
	if Estado.recebeu_presente:
		return
	Estado.receber_presente()
	print("DebugFase: amuleto entregue (%d cargas). Só acontece rodando pelo editor." % Estado.escudos)
