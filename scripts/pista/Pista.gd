class_name Pista
extends RefCounted
## Traçado de uma serra, montado por trechos: retas, curvas abertas, curvas fechadas e grampos (180°).
## A estrada sempre avança morro abaixo (para -Z), então nunca cruza com ela mesma, nem nos grampos.
## Guarda, a cada metro: posição, direção, curvatura (1/raio), inclinação, velocidade segura e onde há guard-rail.
## Sem nós nem desenho: é usada pela física, pelos testes e pelo Mundo.

## Aderência usada para calcular a velocidade segura de cada curva (m/s²).
const ADERENCIA_REF: float = 8.0
const MAX_GRAU: float = 0.13

var cfg: Dictionary
var comprimento: float
var rng := RandomNumberGenerator.new()

var _pos: PackedVector3Array = PackedVector3Array()
var _ang: PackedFloat32Array = PackedFloat32Array()
var _k: PackedFloat32Array = PackedFloat32Array()
var _grau: PackedFloat32Array = PackedFloat32Array()
var _vseg: PackedFloat32Array = PackedFloat32Array()
var _trilho_esq: PackedByteArray = PackedByteArray()
var _trilho_dir: PackedByteArray = PackedByteArray()
## Curvas que pedem atenção: {inicio, fim, raio, kmh, lado (1 = direita), grampo}.
var curvas: Array = []

func _init(config: Dictionary) -> void:
	cfg = config
	rng.seed = int(cfg["seed"])
	_montar()

# ------------------------------------------------------------------ consulta

func _i(dist: float) -> Array:
	var d: float = clampf(dist, 0.0, float(_pos.size() - 1))
	var i: int = mini(int(d), _pos.size() - 2)
	return [i, d - i]

func centro_em(dist: float) -> Vector3:
	var r: Array = _i(dist)
	return _pos[r[0]].lerp(_pos[r[0] + 1], r[1])

func angulo_em(dist: float) -> float:
	var r: Array = _i(dist)
	return lerpf(_ang[r[0]], _ang[r[0] + 1], r[1])

func tangente_em(dist: float) -> Vector3:
	var a: float = angulo_em(dist)
	return Vector3(sin(a), inclinacao_em(dist), -cos(a)).normalized()

func lado_em(dist: float) -> Vector3:
	var a: float = angulo_em(dist)
	return Vector3(cos(a), 0.0, sin(a))

func pos_em(dist: float, lat: float, altura: float = 0.0) -> Vector3:
	return centro_em(dist) + lado_em(dist) * lat + Vector3.UP * altura

## Subida (+) ou descida (-) por metro andado.
func inclinacao_em(dist: float) -> float:
	var r: Array = _i(dist)
	return lerpf(_grau[r[0]], _grau[r[0] + 1], r[1])

## 1/raio, com sinal: + curva para a direita, - para a esquerda, 0 reta.
func curvatura_em(dist: float) -> float:
	var r: Array = _i(dist)
	return lerpf(_k[r[0]], _k[r[0] + 1], r[1])

## Velocidade (m/s) que dá para fazer com folga a partir deste ponto, olhando 70 m à frente.
func vel_segura_em(dist: float) -> float:
	var r: Array = _i(dist)
	return _vseg[r[0]]

## Há guard-rail neste lado (-1 esquerda, 1 direita)?
func trilho_em(dist: float, lado: float) -> bool:
	var r: Array = _i(dist)
	return (_trilho_dir if lado > 0.0 else _trilho_esq)[r[0]] == 1

func base_em(dist: float) -> Basis:
	return Basis.looking_at(tangente_em(dist), Vector3.UP)

## Próxima curva que pede atenção depois de dist, ou {} se não houver.
func proxima_curva(dist: float) -> Dictionary:
	for c in curvas:
		if c["fim"] > dist:
			return c
	return {}

# ------------------------------------------------------------------ montagem

func _montar() -> void:
	var alvo: float = float(cfg["comprimento"])
	var trechos: Array = []  # [comprimento, curvatura, grau]
	var ang: float = 0.0
	var feito: float = 0.0
	var grau_base: float = -float(cfg["queda"]) / alvo
	trechos.append([70.0, 0.0, grau_base * 0.5])
	feito += 70.0
	var zonas: int = 0
	while feito < alvo - 120.0:
		var sorteio: float = rng.randf()
		var novos: Array = []
		# toda serra com grampos tem pelo menos uma zona deles
		var forcar: bool = zonas == 0 and float(cfg["grampos"]) > 0.1 and feito > alvo * 0.4
		if (forcar or sorteio < float(cfg["grampos"])) and feito > 200.0 and feito < alvo - 450.0:
			novos = _zona_de_grampos(ang, grau_base)
			zonas += 1
		elif sorteio < float(cfg["grampos"]) + float(cfg["retas"]):
			var grau_reta: float = grau_base * rng.randf_range(0.9, 1.35)
			if rng.randf() < float(cfg["aclives"]):
				grau_reta = rng.randf_range(0.02, 0.045)
			novos = [[rng.randf_range(110.0, 240.0), 0.0, grau_reta]]
		else:
			novos = _curva_aberta(ang, grau_base)
		for t in novos:
			trechos.append(t)
			ang += t[0] * t[1]
			feito += t[0]
	# volta a apontar morro abaixo e chega numa reta
	if absf(ang) > 0.05:
		var r_fim: float = 60.0
		trechos.append([absf(ang) * r_fim, -signf(ang) / r_fim, grau_base])
		feito += absf(ang) * r_fim
	trechos.append([maxf(alvo - feito, 90.0), 0.0, grau_base * 0.4])
	_amostrar(trechos)

## Uma curva aberta para um novo ângulo entre -70° e 70°, e uma reta curta depois.
func _curva_aberta(ang: float, grau_base: float) -> Array:
	var lim: float = deg_to_rad(70.0)
	var novo: float = ang
	for tentativa in 8:
		novo = rng.randf_range(-lim, lim)
		if absf(novo - ang) > deg_to_rad(28.0):
			break
	var raio: float = rng.randf_range(float(cfg["raio_min"]), float(cfg["raio_max"]))
	var delta: float = novo - ang
	return [
		[absf(delta) * raio, signf(delta) / raio, grau_base * rng.randf_range(0.85, 1.15)],
		[rng.randf_range(25.0, 80.0), 0.0, grau_base * rng.randf_range(0.8, 1.2)],
	]

## Vira de lado na encosta e desce em zigue-zague: perna, grampo, perna, grampo...
func _zona_de_grampos(ang: float, grau_base: float) -> Array:
	var lista: Array = []
	var lado: float = 1.0 if rng.randf() < 0.5 else -1.0
	if absf(ang) > 0.2:
		lado = signf(ang)
	var meta: float = lado * PI * 0.5
	var r_entrada: float = 45.0
	if absf(meta - ang) > 0.01:
		lista.append([absf(meta - ang) * r_entrada, signf(meta - ang) / r_entrada, grau_base])
	var n: int = rng.randi_range(int(cfg["grampos_min"]), int(cfg["grampos_max"]))
	var raio_g: float = float(cfg["raio_grampo"])
	for g in n:
		lista.append([rng.randf_range(55.0, 110.0), 0.0, grau_base * rng.randf_range(1.0, 1.3)])
		var r: float = raio_g * rng.randf_range(0.9, 1.25)
		# de +90° para -90° passando por 0° (morro abaixo): curvatura negativa; e o contrário
		lista.append([PI * r, -lado / r, grau_base * 0.9])
		lado = -lado
	lista.append([rng.randf_range(55.0, 90.0), 0.0, grau_base * 1.15])
	# sai da zona voltando para baixo da encosta
	var ang_saida: float = rng.randf_range(-0.6, 0.6)
	var atual: float = lado * PI * 0.5
	lista.append([absf(ang_saida - atual) * r_entrada, signf(ang_saida - atual) / r_entrada, grau_base])
	return lista

func _amostrar(trechos: Array) -> void:
	var k_bruto: PackedFloat32Array = PackedFloat32Array()
	var g_bruto: PackedFloat32Array = PackedFloat32Array()
	for t in trechos:
		var n: int = maxi(int(round(t[0])), 1)
		# ajusta a curvatura para o arredondamento não mudar o ângulo final
		var k: float = t[1] * t[0] / n
		for j in n:
			k_bruto.append(k)
			g_bruto.append(clampf(t[2], -MAX_GRAU, 0.06))
	# suaviza a entrada das curvas (como a espiral de uma estrada de verdade) sem mudar o ângulo total
	_k = _suavizar(k_bruto, 14)
	_grau = _suavizar(g_bruto, 30)
	# acerta a queda total pedida, mexendo só nos trechos de descida
	var queda_atual: float = 0.0
	var soma_desc: float = 0.0
	for g in _grau:
		queda_atual += g
		if g < 0.0:
			soma_desc += g
	var falta: float = -float(cfg["queda"]) - queda_atual
	if soma_desc < 0.0:
		var fator: float = 1.0 + falta / soma_desc
		for i in _grau.size():
			if _grau[i] < 0.0:
				_grau[i] = maxf(_grau[i] * fator, -MAX_GRAU)
	var n_total: int = _k.size()
	_pos.resize(n_total + 1)
	_ang.resize(n_total + 1)
	_k.append(_k[n_total - 1])
	_grau.append(_grau[n_total - 1])
	var p := Vector3.ZERO
	var a: float = 0.0
	_pos[0] = p
	_ang[0] = 0.0
	for i in n_total:
		var a_meio: float = a + _k[i] * 0.5
		p += Vector3(sin(a_meio), _grau[i], -cos(a_meio))
		a += _k[i]
		_pos[i + 1] = p
		_ang[i + 1] = a
	comprimento = float(n_total)
	_calcular_vseg()
	_calcular_trilhos()
	_achar_curvas()

static func _suavizar(v: PackedFloat32Array, meia: int) -> PackedFloat32Array:
	var n: int = v.size()
	var acum: PackedFloat64Array = PackedFloat64Array()
	acum.resize(n + 1)
	acum[0] = 0.0
	for i in n:
		acum[i + 1] = acum[i] + v[i]
	var saida: PackedFloat32Array = PackedFloat32Array()
	saida.resize(n)
	for i in n:
		var a: int = maxi(i - meia, 0)
		var b: int = mini(i + meia + 1, n)
		saida[i] = (acum[b] - acum[a]) / float(b - a)
	return saida

func _calcular_vseg() -> void:
	var n: int = _k.size()
	var local: PackedFloat32Array = PackedFloat32Array()
	local.resize(n)
	for i in n:
		local[i] = minf(sqrt(ADERENCIA_REF / maxf(absf(_k[i]), 0.0001)), 34.0)
	_vseg.resize(n)
	for i in n:
		var v: float = local[i]
		# frear dá uns 3,8 m/s²: pede a velocidade que ainda permite frear até a curva
		for j in range(i + 1, mini(i + 70, n)):
			v = minf(v, sqrt(local[j] * local[j] + 2.0 * 3.8 * (j - i)))
		_vseg[i] = v

func _calcular_trilhos() -> void:
	var n: int = _k.size()
	_trilho_esq.resize(n)
	_trilho_dir.resize(n)
	for i in n:
		var lado: Vector3 = Vector3(cos(_ang[i]), 0.0, sin(_ang[i]))
		for s in [-1.0, 1.0]:
			# morro abaixo fica para -Z: o lado que olha para baixo da encosta tem grade
			var desce: bool = (lado * s).z < -0.35
			# e o lado de fora de toda curva mais fechada que 150 m
			var fora: bool = absf(_k[i]) > 1.0 / 150.0 and signf(_k[i]) == -s
			(_trilho_dir if s > 0.0 else _trilho_esq)[i] = 1 if desce or fora else 0
	_limpar_trechos(_trilho_esq)
	_limpar_trechos(_trilho_dir)
	# a largada e a chegada têm grade dos dois lados
	for i in n:
		if i < 40 or i > n - 40:
			_trilho_esq[i] = 1
			_trilho_dir[i] = 1

## Junta buracos curtos e tira pedaços curtos de grade (menos de 25 m).
static func _limpar_trechos(v: PackedByteArray) -> void:
	for valor in [0, 1]:
		var i: int = 0
		while i < v.size():
			if v[i] == valor:
				var j: int = i
				while j < v.size() and v[j] == valor:
					j += 1
				if j - i < 25 and i > 0 and j < v.size():
					for x in range(i, j):
						v[x] = 1 - valor
				i = j
			else:
				i += 1

func _achar_curvas() -> void:
	curvas.clear()
	var n: int = _k.size()
	var i: int = 0
	while i < n:
		if absf(_k[i]) > 1.0 / 70.0:
			var j: int = i
			var kmax: float = 0.0
			while j < n and absf(_k[j]) > 1.0 / 90.0:
				kmax = maxf(kmax, absf(_k[j]))
				j += 1
			var raio: float = 1.0 / kmax
			var vel: float = sqrt(ADERENCIA_REF * raio)
			curvas.append({
				"inicio": float(i), "fim": float(j), "raio": raio,
				"kmh": int(floor(vel * 3.6 / 5.0) * 5.0),
				"lado": signf(_k[i]), "grampo": raio < 30.0,
			})
			i = j
		else:
			i += 1
