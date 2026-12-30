class_name Corrida
extends RefCounted
## Física da descida e regras de cada modo. Não desenha nada: Main lê os valores e mostra.
## Unidades: metros, segundos, m/s. Velocidade máxima 34 m/s (122 km/h).

signal aviso(texto: String)
signal batida(forca: float)
signal terminou(venceu: bool, motivo: String)

const VEL_MAX: float = 34.0

var pista: Pista
var modo: String
var obstaculos: Array = []

var s: float = 0.0
var lateral: float = 0.0
var lateral_vel: float = 0.0
var velocidade: float = 0.0
var direcao: float = 0.0
var tuck_amt: float = 0.0
var slide_amt: float = 0.0
var remando: bool = false
var tremor: float = 0.0
var tempo: float = 0.0
var relogio: float = 0.0
var checkpoint: int = 0
var volta: int = 1
var distancia_total: float = 0.0
var pontos: int = 0
var acabou: bool = false

var rival_s: float = 0.0
var rival_vel: float = 0.0
var rival_lateral: float = 1.8

func _init(p: Pista, nome_modo: String, cones: Array) -> void:
	pista = p
	modo = nome_modo
	for c in cones:
		obstaculos.append(c.duplicate())
	relogio = pista.comprimento / 17.0

func tem_rival() -> bool:
	return modo == "Duelo"

## Um passo da física. entrada: direcao (-1..1), freio, tuck, impulso.
func passo(dt: float, entrada: Dictionary) -> void:
	if acabou:
		return
	tempo += dt
	direcao = clampf(float(entrada.get("direcao", 0.0)), -1.0, 1.0)
	var freio: bool = bool(entrada.get("freio", false))
	var tuck: bool = bool(entrada.get("tuck", false))
	var impulso: bool = bool(entrada.get("impulso", false))
	tuck_amt = move_toward(tuck_amt, 1.0 if tuck else 0.0, dt * 4.5)
	var quer_slide: bool = freio and absf(direcao) > 0.45 and velocidade > 11.0
	slide_amt = move_toward(slide_amt, 1.0 if quer_slide else 0.0, dt * 6.0)
	var inclinacao: float = pista.inclinacao_em(s)
	var aceleracao: float = -9.8 * inclinacao * 1.35
	aceleracao -= lerpf(0.0065, 0.0026, tuck_amt) * velocidade * velocidade
	aceleracao -= 0.12
	if freio:
		aceleracao -= lerpf(7.5, 3.2, slide_amt)
	remando = (impulso or inclinacao > 0.015) and velocidade < 14.0 and not freio
	if remando:
		var fase: float = fmod(tempo * 1.55, 1.0)
		aceleracao += maxf(sin(fase * TAU), 0.0) * 4.6
	velocidade = clampf(velocidade + aceleracao * dt, 0.0, VEL_MAX)
	s += velocidade * dt
	distancia_total += velocidade * dt
	var autoridade: float = lerpf(3.2, 8.5, clampf(velocidade / 26.0, 0.0, 1.0)) * (1.0 + slide_amt * 0.55)
	var vel_lat_alvo: float = direcao * autoridade - pista.curvatura_em(s) * velocidade * velocidade * 0.55
	lateral_vel = lerpf(lateral_vel, vel_lat_alvo, clampf(dt * 6.0, 0.0, 1.0))
	lateral += lateral_vel * dt
	var limite: float = Dados.LARGURA - 0.35
	if absf(lateral) > limite:
		lateral = signf(lateral) * limite
		if absf(lateral_vel) > 2.2:
			velocidade *= 0.82
			tremor = 1.0
			batida.emit(0.6)
		lateral_vel = -lateral_vel * 0.35
	tremor = move_toward(tremor, 0.0, dt * 2.4)
	for ob in obstaculos:
		if absf(ob["s"] - s) < 1.1 and absf(ob["lateral"] - lateral) < 0.75 and velocidade > 4.0:
			velocidade *= 0.45
			tremor = 1.4
			pontos = maxi(pontos - 30, 0)
			ob["s"] = -9999.0
			batida.emit(1.0)
			aviso.emit("Cone!")
			break
	_regras_do_modo(dt)

func _regras_do_modo(dt: float) -> void:
	var comp: float = pista.comprimento
	match modo:
		"Contra o tempo":
			relogio -= dt
			var marco: float = comp * float(checkpoint + 1) / 4.0
			if checkpoint < 3 and s >= marco:
				checkpoint += 1
				relogio += 10.0
				pontos += 100
				aviso.emit("+10s")
			if relogio <= 0.0:
				_fim(false, "Tempo esgotado!")
				return
		"Duelo":
			var ritmo: float = 16.5 + sin(rival_s * 0.004) * 2.2
			ritmo += clampf((s - rival_s) * 0.012, -1.6, 1.6)
			rival_vel = clampf(lerpf(rival_vel, ritmo - pista.inclinacao_em(rival_s) * 22.0, dt * 0.8), 6.0, 30.0)
			rival_s += rival_vel * dt
			rival_lateral = sin(rival_s * 0.008) * 2.4
			if rival_s >= comp - 8.0 and s < comp - 8.0:
				_fim(false, "Rival venceu!")
				return
	if s >= comp - 8.0:
		match modo:
			"Estrada infinita":
				volta += 1
				s = 8.0
				velocidade = maxf(velocidade, 13.0)
				aviso.emit("Volta %d" % volta)
			"Treino":
				s = 8.0
				velocidade = maxf(velocidade * 0.6, 8.0)
			_:
				_fim(true, "Chegou!")

func _fim(venceu: bool, motivo: String) -> void:
	acabou = true
	terminou.emit(venceu, motivo)

## Medalha da Carreira pelo tempo: ouro abaixo de comprimento/19 s, prata abaixo de comprimento/15,5 s.
static func medalha(comprimento: float, tempo_s: float) -> String:
	if tempo_s < comprimento / 19.0:
		return "Ouro"
	if tempo_s < comprimento / 15.5:
		return "Prata"
	return "Bronze"

func texto_extra() -> String:
	match modo:
		"Contra o tempo":
			return "Tempo %.0f s" % maxf(relogio, 0.0)
		"Duelo":
			return "1º lugar" if s >= rival_s else "2º lugar"
		"Estrada infinita":
			return "%.1f km" % (distancia_total / 1000.0)
	return Corrida.formatar_tempo(tempo)

static func formatar_tempo(seg: float) -> String:
	var m: int = int(seg) / 60
	return "%d:%05.2f" % [m, seg - m * 60.0]
