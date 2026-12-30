class_name Corrida
extends RefCounted
## Física da descida e regras de cada modo. Não desenha nada: Main lê os valores e mostra.
## Unidades: metros, segundos, m/s. Velocidade máxima 34 m/s (122 km/h).

signal aviso(texto: String)
signal batida(forca: float)
signal tombo(motivo: String)
signal levantou()
signal terminou(venceu: bool, motivo: String)

const VEL_MAX: float = 34.0
## Aderência das rodas (m/s²): normal, agachado (tuck) e de lado (slide).
const ADERENCIA: float = 9.3
const ADERENCIA_TUCK: float = 8.4
const ADERENCIA_SLIDE: float = 6.8
## Até onde vai o asfalto, onde fica a grade e onde termina a terra da beira.
const BORDA_ASFALTO: float = Dados.LARGURA
const POS_GRADE: float = Dados.LARGURA + 0.55
const FIM_DA_BEIRA: float = Dados.LARGURA + 1.9
const TEMPO_NO_CHAO: float = 2.2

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

## Quanto da aderência está em uso (1 = no limite) e há quanto tempo as rodas estão escapando.
var carga: float = 0.0
var escapando: float = 0.0
var na_beira: bool = false
## Tombo: caído no chão, de que lado, e depois de levantar um tempinho sem cair de novo.
var caido: bool = false
var tempo_caido: float = 0.0
var lado_queda: float = 1.0
var protegido: float = 0.0
var quedas: int = 0
var _s_seguro: float = 0.0
var _avisou_curva: float = -1.0
var _avisou_escape: bool = false

var rival_s: float = 0.0
var rival_vel: float = 0.0
var rival_lateral: float = 1.8

func _init(p: Pista, nome_modo: String, cones: Array) -> void:
	pista = p
	modo = nome_modo
	for c in cones:
		obstaculos.append(c.duplicate())
	# relógio inicial: com os três portais (+10 s cada) dá uma folga de uns 12% sobre uma descida limpa
	if modo == "Contra o tempo":
		relogio = Corrida.tempo_referencia(pista) * 1.12 - 30.0

func tem_rival() -> bool:
	return modo == "Duelo"

func aderencia_atual() -> float:
	var g: float = lerpf(ADERENCIA, ADERENCIA_TUCK, tuck_amt)
	g = lerpf(g, ADERENCIA_SLIDE, slide_amt)
	if na_beira:
		g *= 0.6
	return g

## Um passo da física. entrada: direcao (-1..1), freio, tuck, impulso.
func passo(dt: float, entrada: Dictionary) -> void:
	if acabou:
		return
	tempo += dt
	if caido:
		_no_chao(dt)
		_regras_do_modo(dt)
		return
	protegido = maxf(protegido - dt, 0.0)
	direcao = clampf(float(entrada.get("direcao", 0.0)), -1.0, 1.0)
	var freio: bool = bool(entrada.get("freio", false))
	var tuck: bool = bool(entrada.get("tuck", false))
	var impulso: bool = bool(entrada.get("impulso", false))
	tuck_amt = move_toward(tuck_amt, 1.0 if tuck and not freio else 0.0, dt * 4.5)
	var quer_slide: bool = freio and absf(direcao) > 0.45 and velocidade > 9.0
	slide_amt = move_toward(slide_amt, 1.0 if quer_slide else 0.0, dt * 6.0)
	# --- velocidade: ladeira, ar, rolamento, freio e remada
	var inclinacao: float = pista.inclinacao_em(s)
	var aceleracao: float = -9.8 * inclinacao * 1.35
	aceleracao -= lerpf(0.0065, 0.0026, tuck_amt) * velocidade * velocidade
	aceleracao -= 0.12
	if freio:
		# pé no chão freia uns 3,8 m/s²; o slide, de lado, uns 7
		aceleracao -= lerpf(3.8, 7.0, slide_amt)
	remando = (impulso or inclinacao > 0.015) and velocidade < 14.0 and not freio
	if remando:
		var fase: float = fmod(tempo * 1.55, 1.0)
		aceleracao += maxf(sin(fase * TAU), 0.0) * 4.6
	if na_beira:
		aceleracao -= 2.6 + velocidade * 0.08
	# --- curva: as rodas seguram a curva até o limite da aderência; passou dele, o skate escorrega para fora
	var k: float = pista.curvatura_em(s)
	var centripeta: float = velocidade * velocidade * k
	var autoridade: float = lerpf(3.2, 8.5, clampf(velocidade / 26.0, 0.0, 1.0)) * (1.0 + slide_amt * 0.55)
	# quem só segura o skate na curva ainda é puxado um pouco para fora: tem de virar junto
	var vel_lat_alvo: float = direcao * autoridade - centripeta * 0.3
	var acel_rel: float = clampf((vel_lat_alvo - lateral_vel) * 6.0, -6.0, 6.0)
	var g: float = aderencia_atual()
	var pedida: float = acel_rel + centripeta
	carga = absf(centripeta) / g
	if absf(pedida) > g:
		# as rodas dão no máximo a aderência: o que passar disso vira escorregar para fora
		acel_rel = signf(pedida) * g - centripeta
	# só a curva já pede mais do que as rodas seguram: o skate está escapando
	# (no slide de propósito ele já vai de lado: aí não conta como perder o controle)
	if carga > 1.0 and slide_amt < 0.2 and not quer_slide:
		escapando += dt
		velocidade -= (absf(centripeta) - g) * 0.12 * dt
		tremor = maxf(tremor, 0.5)
	else:
		escapando = maxf(escapando - dt * 2.0, 0.0)
	if escapando > 0.25 and not _avisou_escape:
		_avisou_escape = true
		aviso.emit("Rodas escapando!")
	elif escapando == 0.0:
		_avisou_escape = false
	# muito rápido sem tuck: o skate começa a tremer (speed wobble)
	if velocidade > 30.0 and tuck_amt < 0.5:
		tremor = maxf(tremor, (velocidade - 30.0) * 0.18)
	lateral_vel += acel_rel * dt
	velocidade = clampf(velocidade + aceleracao * dt, 0.0, VEL_MAX)
	s += velocidade * dt
	distancia_total += velocidade * dt
	lateral += lateral_vel * dt
	tremor = move_toward(tremor, 0.0, dt * 2.4)
	if escapando > 0.9 and velocidade > 9.0 and protegido <= 0.0:
		_cair("Perdeu a aderência na curva", signf(lateral_vel) if lateral_vel != 0.0 else 1.0)
		return
	# --- beira da estrada: terra, grade ou barranco
	_beira(dt)
	if caido:
		return
	if not na_beira and escapando < 0.1 and absf(lateral) < BORDA_ASFALTO - 0.5:
		_s_seguro = s
	for ob in obstaculos:
		if absf(ob["s"] - s) < 1.1 and absf(ob["lateral"] - lateral) < 0.75 and velocidade > 4.0:
			velocidade *= 0.45
			tremor = 1.4
			pontos = maxi(pontos - 30, 0)
			ob["s"] = -9999.0
			batida.emit(1.0)
			aviso.emit("Cone!")
			break
	_aviso_de_curva()
	_regras_do_modo(dt)

func _beira(dt: float) -> void:
	var lado: float = signf(lateral)
	na_beira = absf(lateral) > BORDA_ASFALTO
	if na_beira:
		tremor = maxf(tremor, 0.35 + velocidade * 0.02)
	if pista.trilho_em(s, lado):
		if absf(lateral) > POS_GRADE - 0.3:
			lateral = lado * (POS_GRADE - 0.3)
			var choque: float = absf(lateral_vel)
			if lateral_vel * lado > 0.0:
				# bateu forte na grade: cai; de leve: raspa e volta
				if (choque > 4.5 or (choque > 2.8 and velocidade > 17.0)) and protegido <= 0.0:
					_cair("Bateu no guard-rail", -lado)
					return
				if choque > 1.5:
					velocidade *= 0.82
					tremor = 1.0
					batida.emit(0.6)
				lateral_vel = -lateral_vel * 0.35
	elif absf(lateral) > FIM_DA_BEIRA:
		if protegido <= 0.0:
			_cair("Saiu da pista", lado)
		else:
			lateral = lado * FIM_DA_BEIRA
			lateral_vel = 0.0

func _cair(motivo: String, lado: float) -> void:
	caido = true
	tempo_caido = 0.0
	lado_queda = lado if lado != 0.0 else 1.0
	quedas += 1
	pontos = maxi(pontos - 50, 0)
	slide_amt = 0.0
	tuck_amt = 0.0
	escapando = 0.0
	tremor = 1.6
	batida.emit(1.4)
	tombo.emit(motivo)

## Escorrega pelo chão até parar e levanta de volta no asfalto, um pouco antes de onde caiu.
func _no_chao(dt: float) -> void:
	tempo_caido += dt
	velocidade = move_toward(velocidade, 0.0, dt * 14.0)
	s += velocidade * dt
	lateral = clampf(lateral + lateral_vel * dt, -FIM_DA_BEIRA - 1.0, FIM_DA_BEIRA + 1.0)
	lateral_vel = move_toward(lateral_vel, 0.0, dt * 8.0)
	tremor = move_toward(tremor, 0.0, dt * 1.5)
	if tempo_caido >= TEMPO_NO_CHAO:
		caido = false
		s = clampf(minf(_s_seguro, s - 6.0), 8.0, pista.comprimento - 10.0)
		lateral = 0.0
		lateral_vel = 0.0
		velocidade = 0.0
		na_beira = false
		protegido = 1.5
		levantou.emit()

func _aviso_de_curva() -> void:
	var c: Dictionary = pista.proxima_curva(s)
	if c.is_empty() or c["inicio"] == _avisou_curva:
		return
	var falta: float = c["inicio"] - s
	if falta > 0.0 and falta < 95.0 and c["raio"] < 45.0:
		_avisou_curva = c["inicio"]
		var nome: String = "Grampo" if c["grampo"] else "Curva fechada"
		var seta: String = "→" if c["lado"] > 0.0 else "←"
		aviso.emit("%s %s %d km/h" % [nome, seta, c["kmh"]])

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
			# o rival desce no ritmo de uma descida limpa, uns 7% mais devagar, e aperta ou alivia conforme a distância
			var perfil: PackedFloat32Array = Corrida.ritmo_referencia(pista)
			var idx: int = clampi(int(rival_s), 0, perfil.size() - 1)
			var ritmo: float = perfil[idx] * 0.93 + sin(rival_s * 0.004) * 0.8
			ritmo += clampf((s - rival_s) * 0.01, -1.2, 1.2)
			ritmo = minf(ritmo, pista.vel_segura_em(rival_s) * 0.97)
			rival_vel = clampf(move_toward(rival_vel, ritmo, dt * (4.5 if ritmo < rival_vel else 2.0)), 4.0, 30.0)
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

## Piloto automático: freia antes das curvas fechadas, tuck nas retas, vira junto na curva e mira o centro.
## Serve para medir o tempo de uma descida limpa e para os testes.
static func piloto(c: Corrida) -> Dictionary:
	var v: float = c.velocidade
	var k: float = c.pista.curvatura_em(c.s + v * 0.25)
	var autoridade: float = lerpf(3.2, 8.5, clampf(v / 26.0, 0.0, 1.0))
	var compensa: float = v * v * k * 0.3 / autoridade
	var d: float = clampf(compensa + (0.0 - c.lateral) * 0.5 - c.lateral_vel * 0.2, -1.0, 1.0)
	var frear: bool = v > c.pista.vel_segura_em(c.s) + 0.5
	return {"direcao": d, "tuck": not frear and absf(k) < 0.012, "freio": frear, "impulso": true}

## Tempo de uma descida limpa do piloto automático nesta serra (guardado na pista depois da 1ª vez).
static func tempo_referencia(p: Pista) -> float:
	if not p.has_meta("tempo_ref"):
		_medir_referencia(p)
	return float(p.get_meta("tempo_ref"))

## Velocidade da descida limpa a cada metro (usada pelo rival do Duelo).
static func ritmo_referencia(p: Pista) -> PackedFloat32Array:
	if not p.has_meta("ritmo_ref"):
		_medir_referencia(p)
	return p.get_meta("ritmo_ref")

static func _medir_referencia(p: Pista) -> void:
	var c := Corrida.new(p, "Treino_ref", [])
	var ritmo := PackedFloat32Array()
	ritmo.resize(int(p.comprimento) + 1)
	ritmo.fill(0.0)
	var dt: float = 1.0 / 30.0
	var n: int = 0
	while c.s < p.comprimento - 8.0 and n < 30 * 900:
		c.passo(dt, Corrida.piloto(c))
		var i: int = clampi(int(c.s), 0, ritmo.size() - 1)
		ritmo[i] = maxf(c.velocidade, 4.0)
		n += 1
	# preenche os metros pulados entre um passo e outro
	var ultimo: float = 6.0
	for i in ritmo.size():
		if ritmo[i] == 0.0:
			ritmo[i] = ultimo
		ultimo = ritmo[i]
	p.set_meta("tempo_ref", c.tempo)
	p.set_meta("ritmo_ref", ritmo)

## Medalha da Carreira pelo tempo, comparado com uma descida limpa da serra (Pista.tempo_referencia).
## Ouro: até 5% acima dela. Prata: até 25% acima.
static func medalha(referencia: float, tempo_s: float) -> String:
	if tempo_s <= referencia * 1.05:
		return "Ouro"
	if tempo_s <= referencia * 1.25:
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
