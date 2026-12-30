class_name Dados
extends RefCounted
## Dados fixos do jogo: serras, modos e textos das novidades.

const SERVIDOR: String = "https://venus-servidor.tonysantquees95.workers.dev"
const REPO: String = "tonysantquees95-code/longboard-serra"
const APP_ID: String = "longboard"

## Largura da metade da pista (m). A pista inteira tem 9 m de asfalto.
const LARGURA: float = 4.5

const SERRAS: Array = [
	{"nome": "Graciosa · PR", "comprimento": 2800.0, "curva": 55.0, "freq": 0.0045, "queda": 190.0, "aclive": 14.0, "nevoa": Color(0.72, 0.8, 0.88), "seed": 11},
	{"nome": "Rio do Rastro · SC", "comprimento": 3200.0, "curva": 80.0, "freq": 0.006, "queda": 300.0, "aclive": 8.0, "nevoa": Color(0.68, 0.78, 0.9), "seed": 23},
	{"nome": "Corvo Branco · SC", "comprimento": 3000.0, "curva": 70.0, "freq": 0.0055, "queda": 260.0, "aclive": 18.0, "nevoa": Color(0.75, 0.8, 0.85), "seed": 37},
	{"nome": "Serra do Mar · SP", "comprimento": 3400.0, "curva": 60.0, "freq": 0.004, "queda": 240.0, "aclive": 22.0, "nevoa": Color(0.7, 0.82, 0.86), "seed": 41},
	{"nome": "Estrada Real · MG", "comprimento": 3600.0, "curva": 48.0, "freq": 0.0035, "queda": 210.0, "aclive": 26.0, "nevoa": Color(0.85, 0.8, 0.7), "seed": 53},
]

const MODOS: Array = ["Contra o tempo", "Duelo", "Carreira", "Treino", "Estrada infinita"]

const DESCRICAO_MODOS: Dictionary = {
	"Contra o tempo": "Chegue antes do relógio zerar. Cada portal azul dá +10 s.",
	"Duelo": "Desça lado a lado com um rival e chegue primeiro.",
	"Carreira": "Vença uma serra para liberar a próxima. Medalha pelo tempo.",
	"Treino": "Sem cones e sem pressa: a pista recomeça no fim.",
	"Estrada infinita": "A descida não acaba. Veja até onde você vai.",
}

## Novidades, a mais nova primeiro. Cada uma tem um id fixo.
## Só aparece o que a pessoa ainda não viu; na primeira instalação, nada aparece.
const NOVIDADES: Array = [
	{"id": "etapa-1", "titulo": "Base nova do jogo", "itens": [
		"Tudo cabe entre as barras do celular, sem nada escondido.",
		"Menu, pausa e ajustes no visual da Vetorial Tech.",
		"Som do vento, das rodas, do slide e das batidas.",
		"Entrada com o Vetorial ID e botão Atualizar dentro do jogo.",
		"Modo leve para computador e celular mais simples.",
	]},
]
