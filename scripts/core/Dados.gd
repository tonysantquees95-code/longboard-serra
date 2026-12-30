class_name Dados
extends RefCounted
## Dados fixos do jogo: serras, modos e textos das novidades.

const SERVIDOR: String = "https://venus-servidor.tonysantquees95.workers.dev"
const REPO: String = "tonysantquees95-code/longboard-serra"
const APP_ID: String = "longboard"

## Largura da metade da pista (m). A pista inteira tem 9 m de asfalto.
const LARGURA: float = 4.5

## Cada serra tem um jeito: quantos grampos (curvas de 180°), raio das curvas, retas, subidas e queda total.
## grampos/retas: chance de cada trecho ser uma zona de grampos ou uma reta; o resto vira curva aberta.
const SERRAS: Array = [
	{"nome": "Graciosa · PR", "comprimento": 2800.0, "queda": 220.0, "grampos": 0.14, "grampos_min": 2, "grampos_max": 3, "raio_grampo": 22.0, "raio_min": 35.0, "raio_max": 90.0, "retas": 0.2, "aclives": 0.1, "nevoa": Color(0.72, 0.8, 0.88), "seed": 11},
	{"nome": "Rio do Rastro · SC", "comprimento": 3200.0, "queda": 330.0, "grampos": 0.45, "grampos_min": 3, "grampos_max": 5, "raio_grampo": 15.0, "raio_min": 30.0, "raio_max": 70.0, "retas": 0.12, "aclives": 0.0, "nevoa": Color(0.68, 0.78, 0.9), "seed": 23},
	{"nome": "Corvo Branco · SC", "comprimento": 3000.0, "queda": 320.0, "grampos": 0.3, "grampos_min": 2, "grampos_max": 3, "raio_grampo": 16.0, "raio_min": 25.0, "raio_max": 60.0, "retas": 0.18, "aclives": 0.0, "nevoa": Color(0.75, 0.8, 0.85), "seed": 37},
	{"nome": "Serra do Mar · SP", "comprimento": 3400.0, "queda": 260.0, "grampos": 0.08, "grampos_min": 2, "grampos_max": 2, "raio_grampo": 24.0, "raio_min": 80.0, "raio_max": 180.0, "retas": 0.3, "aclives": 0.05, "nevoa": Color(0.7, 0.82, 0.86), "seed": 41},
	{"nome": "Estrada Real · MG", "comprimento": 3600.0, "queda": 180.0, "grampos": 0.0, "grampos_min": 2, "grampos_max": 2, "raio_grampo": 30.0, "raio_min": 60.0, "raio_max": 140.0, "retas": 0.35, "aclives": 0.3, "nevoa": Color(0.85, 0.8, 0.7), "seed": 53},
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
	{"id": "etapa-2", "titulo": "Serras de verdade", "itens": [
		"Grampos e curvas fechadas, como no Rio do Rastro.",
		"Placa e aviso com a velocidade de cada curva fechada.",
		"Rápido demais na curva, as rodas escapam: freie ou faça o slide.",
		"Tombo na grade forte, no barranco ou ao perder a aderência.",
		"O rival do Duelo também freia nos grampos.",
	]},
	{"id": "etapa-1", "titulo": "Base nova do jogo", "itens": [
		"Tudo cabe entre as barras do celular, sem nada escondido.",
		"Menu, pausa e ajustes no visual da Vetorial Tech.",
		"Som do vento, das rodas, do slide e das batidas.",
		"Entrada com o Vetorial ID e botão Atualizar dentro do jogo.",
		"Modo leve para computador e celular mais simples.",
	]},
]
