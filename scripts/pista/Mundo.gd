class_name Mundo
extends Node3D
## Monta a serra: encosta (um relevo só para a serra inteira, que acompanha os grampos), asfalto, faixas,
## guard-rail onde a estrada tem barranco ou curva, árvores, pedras, montanhas, nuvens, placas, cones e portais.
## Tudo gerado por código. As texturas de ruído ficam guardadas e são reaproveitadas entre serras.

static var _texturas: Dictionary = {}
static var _materiais: Dictionary = {}

var pista: Pista
var perfil: Dictionary
var obstaculos: Array = []
var rng := RandomNumberGenerator.new()

## Relevo em grade: altura e distância até a estrada mais perto em cada ponto.
const RAIO_TERRENO: float = 90.0
## Margem do relevo em volta da estrada inteira; longe dela o relevo vem de uma média suave das alturas.
const MARGEM_TERRENO: float = 160.0
var _t_passo: float = 8.0
var _t_x0: float = 0.0
var _t_z0: float = 0.0
var _t_nx: int = 0
var _t_nz: int = 0
var _t_alt: PackedFloat32Array = PackedFloat32Array()
var _t_dist: PackedFloat32Array = PackedFloat32Array()
## Pontos da estrada a cada 20 m, para conferir se algo cairia em cima dela.
var _amostras_longe: PackedVector3Array = PackedVector3Array()

static func limpar_cache() -> void:
	_texturas.clear()
	_materiais.clear()

func construir(p: Pista, com_cones: bool, com_portais: bool, perfil_qualidade: Dictionary) -> void:
	pista = p
	perfil = perfil_qualidade
	obstaculos.clear()
	rng.seed = int(pista.cfg["seed"])
	var comp: float = pista.comprimento
	_amostras_longe.clear()
	var dd: float = 0.0
	while dd <= comp:
		_amostras_longe.append(pista.centro_em(dd))
		dd += 20.0
	_terreno(comp)
	add_child(fita([-6.4, -5.6, -Dados.LARGURA, Dados.LARGURA, 5.6, 6.4], [-0.2, -0.04, 0.0, 0.0, -0.04, -0.2], material_pbr(Color(0.32, 0.27, 0.2), 0.98, 0.0, 59, 0.1, 3.0), 10.0, 0.05))
	# asfalto liso (ruído fino e escuro, sem parecer cascalho)
	add_child(fita([-Dados.LARGURA, Dados.LARGURA], [0.02, 0.02], material_pbr(Color(0.2, 0.2, 0.22), 0.9, 0.0, 71, 0.5, 0.6, 0.12), 8.0, 0.16))
	for lado in [-1.0, 1.0]:
		add_child(fita([lado * (Dados.LARGURA - 0.35), lado * (Dados.LARGURA - 0.12)], [0.045, 0.045], material_simples(Color(0.92, 0.92, 0.9), 0.6), 10.0, 0.05))
	_guard_rail(comp)
	_faixa_central(comp)
	_vegetacao(comp)
	_montanhas(comp)
	_nuvens(comp)
	_placas(comp)
	if com_cones:
		_cones(comp)
	arco(8.0, Color(0.93, 0.44, 0.84), str(pista.cfg["nome"]))
	arco(comp - 8.0, Color(0.2, 0.85, 0.5), "CHEGADA")
	if com_portais:
		for i in range(1, 4):
			arco(comp * i / 4.0, Color(0.3, 0.65, 1.0), "+10s")

# ------------------------------------------------------------------ materiais

func textura_ruido(seed_v: int, freq: float, escuro: Color, claro: Color, normal_map: bool = false) -> NoiseTexture2D:
	var tam: int = int(perfil.get("textura", 128))
	var chave: String = "%d|%f|%s|%s|%s|%d" % [seed_v, freq, escuro, claro, normal_map, tam]
	if _texturas.has(chave):
		return _texturas[chave]
	var ruido := FastNoiseLite.new()
	ruido.seed = seed_v
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = freq
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = tam
	tex.height = tam
	tex.seamless = true
	tex.noise = ruido
	if normal_map:
		tex.as_normal_map = true
		tex.bump_strength = 1.2
	else:
		var grad := Gradient.new()
		grad.set_color(0, escuro)
		grad.set_color(1, claro)
		tex.color_ramp = grad
	_texturas[chave] = tex
	return tex

## contraste: quanto a textura varia em volta da cor (0.12 = asfalto quase liso).
func material_pbr(cor: Color, rugosidade: float, metalico: float = 0.0, seed_v: int = 7, freq: float = 0.08, escala_uv: float = 1.0, contraste: float = 0.2) -> StandardMaterial3D:
	var relevo: bool = bool(perfil.get("relevo", true))
	var chave: String = "%s|%f|%f|%d|%f|%f|%f|%s|%d" % [cor, rugosidade, metalico, seed_v, freq, escala_uv, contraste, relevo, int(perfil.get("textura", 128))]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = textura_ruido(seed_v, freq, cor.darkened(contraste), cor.lightened(contraste * 0.7))
	if relevo:
		m.normal_enabled = true
		m.normal_texture = textura_ruido(seed_v + 100, freq * 1.6, Color.BLACK, Color.WHITE, true)
		m.normal_scale = 0.3
	m.roughness = rugosidade
	m.metallic = metalico
	m.metallic_specular = 0.12 if metalico < 0.1 else 0.6
	m.uv1_scale = Vector3(escala_uv, escala_uv, escala_uv)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_materiais[chave] = m
	return m

func material_simples(cor: Color, rugosidade: float = 0.7, metalico: float = 0.0, emissao: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metalico
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	return m

# ------------------------------------------------------------------ peças

## Faixa ao longo da estrada (asfalto, linhas, terra, grade). Passo menor nas curvas fechadas,
## e cortada em pedaços de 250 m para a câmera só desenhar o que está à vista.
func fita(offsets: Array, alturas: Array, mat: Material, passo: float = 10.0, uv_v: float = 0.08, de: float = 0.0, ate: float = -1.0) -> Node3D:
	if ate < 0.0:
		ate = pista.comprimento
	var grupo := Node3D.new()
	var s0: float = de
	while s0 < ate - 0.01:
		var fim_pedaco: float = minf(s0 + 250.0, ate)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		while s0 < fim_pedaco - 0.01:
			var k: float = absf(pista.curvatura_em(s0))
			var p_local: float = passo if k < 1.0 / 120.0 else maxf(2.5, minf(passo, 0.12 / k))
			var s1: float = minf(s0 + p_local, fim_pedaco)
			for j in offsets.size() - 1:
				var a: Vector3 = pista.pos_em(s0, offsets[j], alturas[j])
				var b: Vector3 = pista.pos_em(s0, offsets[j + 1], alturas[j + 1])
				var c: Vector3 = pista.pos_em(s1, offsets[j], alturas[j])
				var d: Vector3 = pista.pos_em(s1, offsets[j + 1], alturas[j + 1])
				st.set_uv(Vector2(0, s0 * uv_v)); st.add_vertex(a)
				st.set_uv(Vector2(0, s1 * uv_v)); st.add_vertex(c)
				st.set_uv(Vector2(1, s0 * uv_v)); st.add_vertex(b)
				st.set_uv(Vector2(1, s0 * uv_v)); st.add_vertex(b)
				st.set_uv(Vector2(0, s1 * uv_v)); st.add_vertex(c)
				st.set_uv(Vector2(1, s1 * uv_v)); st.add_vertex(d)
			s0 = s1
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grupo.add_child(mi)
	return grupo

func caixa(tam: Vector3, mat: Material, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tam
	mi.mesh = mesh
	mi.material_override = mat
	pai.add_child(mi)
	return mi

func multimesh(mesh: Mesh, mat: Material, transforms: Array, cores: Array = [], sombra: bool = true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if cores.size() == transforms.size() and not cores.is_empty():
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, cores[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra and perfil.get("sombra", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi

func arco(dist: float, cor: Color, texto: String) -> void:
	var mat := material_simples(Color(0.09, 0.08, 0.16), 0.4, 0.2, 0.25)
	var base: Basis = pista.base_em(dist)
	for lado in [-1.0, 1.0]:
		var poste := caixa(Vector3(0.35, 6.0, 0.35), mat, self)
		poste.global_transform = Transform3D(base, pista.pos_em(dist, lado * (Dados.LARGURA + 0.8), 3.0))
	var faixa := caixa(Vector3((Dados.LARGURA + 0.8) * 2.0, 0.95, 0.25), mat, self)
	faixa.global_transform = Transform3D(base, pista.pos_em(dist, 0.0, 6.2))
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 128
	rotulo.pixel_size = 0.01
	rotulo.modulate = cor.lightened(0.35)
	rotulo.outline_size = 16
	add_child(rotulo)
	# o texto fica na frente da faixa, virado para quem desce
	rotulo.global_transform = Transform3D(base, pista.pos_em(dist, 0.0, 6.2) - pista.tangente_em(dist) * 0.3)

func _guard_rail(comp: float) -> void:
	var postes: Array = []
	var mat_trilho := material_pbr(Color(0.62, 0.65, 0.68), 0.35, 0.85, 83, 0.2, 2.0)
	mat_trilho.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lado in [-1.0, 1.0]:
		var pos_lat: float = lado * (Dados.LARGURA + 0.72)
		var d: float = 0.0
		var inicio: float = -1.0
		while d <= comp:
			var tem: bool = d < comp and pista.trilho_em(d, lado)
			if tem and inicio < 0.0:
				inicio = d
			if tem and fmod(d, 8.0) < 0.5:
				postes.append(Transform3D(pista.base_em(d), pista.pos_em(d, lado * (Dados.LARGURA + 0.7), 0.45)))
			if not tem and inicio >= 0.0:
				add_child(fita([pos_lat, pos_lat], [0.55, 0.85], mat_trilho, 10.0, 0.05, inicio, d))
				inicio = -1.0
			d += 2.0
	var poste_mesh := BoxMesh.new()
	poste_mesh.size = Vector3(0.14, 0.9, 0.14)
	add_child(multimesh(poste_mesh, material_simples(Color(0.45, 0.47, 0.5), 0.45, 0.8), postes))

# ------------------------------------------------------------------ relevo

## Uma grade de relevo para a serra toda. Cada ponto mistura a altura dos trechos de estrada perto dele:
## sobe para o lado do morro (+Z, de onde a estrada vem) e desce para o lado do vale.
## Até 9 m da estrada fica plano e um pouco abaixo do asfalto, para nunca cobrir a pista.
func _terreno(comp: float) -> void:
	_t_passo = float(perfil.get("terreno", 8.0))
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	var amostras: Array = []
	var d: float = 0.0
	while d <= comp:
		var c: Vector3 = pista.centro_em(d)
		amostras.append(c)
		mn = Vector2(minf(mn.x, c.x), minf(mn.y, c.z))
		mx = Vector2(maxf(mx.x, c.x), maxf(mx.y, c.z))
		d += _t_passo * 0.75
	_t_x0 = mn.x - MARGEM_TERRENO
	_t_z0 = mn.y - MARGEM_TERRENO
	_t_nx = int((mx.x - mn.x + MARGEM_TERRENO * 2.0) / _t_passo) + 2
	_t_nz = int((mx.y - mn.y + MARGEM_TERRENO * 2.0) / _t_passo) + 2
	var total: int = _t_nx * _t_nz
	var soma_p := PackedFloat32Array()
	soma_p.resize(total)
	soma_p.fill(0.0)
	var soma_v := PackedFloat32Array()
	soma_v.resize(total)
	soma_v.fill(0.0)
	_t_dist.resize(total)
	_t_dist.fill(1e9)
	var r_cel: int = int(ceil(RAIO_TERRENO / _t_passo))
	for c in amostras:
		var ci: int = int((c.x - _t_x0) / _t_passo)
		var cj: int = int((c.z - _t_z0) / _t_passo)
		for j in range(maxi(cj - r_cel, 0), mini(cj + r_cel + 1, _t_nz)):
			var pz: float = _t_z0 + j * _t_passo
			var dz: float = pz - c.z
			for i in range(maxi(ci - r_cel, 0), mini(ci + r_cel + 1, _t_nx)):
				var dx: float = _t_x0 + i * _t_passo - c.x
				var dist: float = sqrt(dx * dx + dz * dz)
				if dist > RAIO_TERRENO:
					continue
				var idx: int = j * _t_nx + i
				if dist < _t_dist[idx]:
					_t_dist[idx] = dist
				var longe: float = maxf(dist - 9.0, 0.0)
				var u: float = dz / maxf(dist, 0.001)
				# o barranco sobe até uns 16 m e o vale desce até uns 24 m, suavizando com a distância
				var subida: float = 16.0 * (1.0 - exp(-longe / 30.0))
				var descida: float = 24.0 * (1.0 - exp(-longe / 55.0))
				var valor: float = c.y - 0.3 + (subida * u if u > 0.0 else descida * u) - longe * 0.05 * (1.0 - absf(u))
				var peso: float = 1.0 / pow(maxf(dist - 3.0, 0.7), 3.0)
				soma_p[idx] += peso
				soma_v[idx] += peso * valor
	# longe da estrada: média das alturas da estrada (pesada pela distância), numa grade grossa de 40 m,
	# um pouco abaixo, subindo para o lado de onde a serra vem (+Z). Assim não sobra buraco entre os trechos.
	var grosso: float = 40.0
	var gnx: int = int(_t_nx * _t_passo / grosso) + 2
	var gnz: int = int(_t_nz * _t_passo / grosso) + 2
	var longe_alt := PackedFloat32Array()
	longe_alt.resize(gnx * gnz)
	for gj in gnz:
		for gi in gnx:
			var gx: float = _t_x0 + gi * grosso
			var gz: float = _t_z0 + gj * grosso
			var sp: float = 0.0
			var sv: float = 0.0
			for a in _amostras_longe:
				var dist2: float = (a.x - gx) * (a.x - gx) + (a.z - gz) * (a.z - gz) + 400.0
				var w: float = 1.0 / (dist2 * dist2)
				sp += w
				sv += w * (a.y + clampf((gz - a.z) * 0.12, -24.0, 16.0))
			longe_alt[gj * gnx + gi] = sv / sp - 4.0
	_t_alt.resize(total)
	for j in _t_nz:
		for i in _t_nx:
			var idx: int = j * _t_nx + i
			var fx: float = clampf(i * _t_passo / grosso, 0.0, gnx - 1.001)
			var fz: float = clampf(j * _t_passo / grosso, 0.0, gnz - 1.001)
			var ii: int = int(fx)
			var jj: int = int(fz)
			var h_longe: float = lerpf(lerpf(longe_alt[jj * gnx + ii], longe_alt[jj * gnx + ii + 1], fx - ii), lerpf(longe_alt[(jj + 1) * gnx + ii], longe_alt[(jj + 1) * gnx + ii + 1], fx - ii), fz - jj)
			if soma_p[idx] > 0.0:
				var mistura: float = smoothstep(55.0, RAIO_TERRENO, _t_dist[idx])
				_t_alt[idx] = lerpf(soma_v[idx] / soma_p[idx], h_longe, mistura)
			else:
				_t_alt[idx] = h_longe
	# malha com cores (grama no plano, terra e pedra onde é íngreme), em blocos de 16x16 para a câmera
	# desenhar só os blocos à vista
	var mat: StandardMaterial3D = material_pbr(Color(0.75, 0.75, 0.75), 0.96, 0.0, 31, 0.05, 1.0, 0.18).duplicate()
	mat.vertex_color_use_as_albedo = true
	var bloco: int = 16
	for bj in range(0, _t_nz - 1, bloco):
		for bi in range(0, _t_nx - 1, bloco):
			var mi := _bloco_terreno(bi, bj, mini(bi + bloco, _t_nx - 1), mini(bj + bloco, _t_nz - 1))
			if mi:
				mi.material_override = mat
				mi.visibility_range_end = float(perfil.get("longe", 1000.0)) + 150.0
				add_child(mi)

func _bloco_terreno(i0: int, j0: int, i1: int, j1: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grama := Color(0.13, 0.3, 0.12)
	var grama2 := Color(0.2, 0.36, 0.13)
	var pedra := Color(0.38, 0.36, 0.33)
	var algum: bool = false
	for j in range(j0, j1):
		for i in range(i0, i1):
			var a: int = j * _t_nx + i
			var b: int = a + 1
			var c2: int = a + _t_nx
			var e: int = c2 + 1
			algum = true
			for idx in [a, c2, b, b, c2, e]:
				var ii: int = idx % _t_nx
				var jj: int = idx / _t_nx
				var inc: float = _inclinacao_terreno(ii, jj)
				var cor: Color = grama.lerp(grama2, fposmod(sin(ii * 1.7 + jj * 2.3) * 43.0, 1.0) * 0.6)
				cor = cor.lerp(pedra, clampf((inc - 0.55) * 2.2, 0.0, 1.0))
				st.set_color(cor)
				var pos := Vector3(_t_x0 + ii * _t_passo, _t_alt[idx], _t_z0 + jj * _t_passo)
				st.set_uv(Vector2(pos.x, pos.z) * 0.04)
				st.add_vertex(pos)
	if not algum:
		return null
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _inclinacao_terreno(i: int, j: int) -> float:
	var i0: int = maxi(i - 1, 0)
	var i1: int = mini(i + 1, _t_nx - 1)
	var j0: int = maxi(j - 1, 0)
	var j1: int = mini(j + 1, _t_nz - 1)
	var gx: float = (_t_alt[j * _t_nx + i1] - _t_alt[j * _t_nx + i0]) / ((i1 - i0) * _t_passo)
	var gz: float = (_t_alt[j1 * _t_nx + i] - _t_alt[j0 * _t_nx + i]) / ((j1 - j0) * _t_passo)
	if absf(gx) > 100.0 or absf(gz) > 100.0:
		return 0.0
	return sqrt(gx * gx + gz * gz)

## Altura do relevo num ponto (x, z) do mundo.
func altura_terreno(x: float, z: float) -> float:
	var fx: float = clampf((x - _t_x0) / _t_passo, 0.0, _t_nx - 1.001)
	var fz: float = clampf((z - _t_z0) / _t_passo, 0.0, _t_nz - 1.001)
	var i: int = int(fx)
	var j: int = int(fz)
	var tx: float = fx - i
	var tz: float = fz - j
	var h00: float = _t_alt[j * _t_nx + i]
	var h10: float = _t_alt[j * _t_nx + i + 1]
	var h01: float = _t_alt[(j + 1) * _t_nx + i]
	var h11: float = _t_alt[(j + 1) * _t_nx + i + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)

## Distância (m) até a estrada mais perto, contando todos os trechos.
func dist_estrada(x: float, z: float) -> float:
	var i: int = clampi(int(round((x - _t_x0) / _t_passo)), 0, _t_nx - 1)
	var j: int = clampi(int(round((z - _t_z0) / _t_passo)), 0, _t_nz - 1)
	return _t_dist[j * _t_nx + i]

func _longe_da_estrada(p: Vector3, folga: float) -> bool:
	for a in _amostras_longe:
		if Vector2(a.x - p.x, a.z - p.z).length() < folga:
			return false
	return true

func _faixa_central(comp: float) -> void:
	var faixas: Array = []
	var d: float = 6.0
	while d < comp:
		faixas.append(Transform3D(pista.base_em(d), pista.pos_em(d, 0.0, 0.05)))
		d += 14.0
	var faixa_mesh := BoxMesh.new()
	faixa_mesh.size = Vector3(0.16, 0.02, 3.2)
	add_child(multimesh(faixa_mesh, material_simples(Color(0.95, 0.75, 0.15), 0.6), faixas, [], false))

func _vegetacao(comp: float) -> void:
	var densidade: float = float(perfil.get("arvores", 1.0))
	var troncos: Array = []
	var copas: Array = []
	var cores_copa: Array = []
	var pedras: Array = []
	var d: float = 15.0
	while d < comp:
		for lado in [-1.0, 1.0]:
			if rng.randf() < 0.82 * densidade:
				var lat: float = lado * rng.randf_range(10.0, 55.0)
				var esc: float = rng.randf_range(0.8, 1.7)
				var pos: Vector3 = pista.pos_em(d + rng.randf_range(-5.0, 5.0), lat)
				if dist_estrada(pos.x, pos.z) < 9.5:
					continue
				pos.y = altura_terreno(pos.x, pos.z) - 0.2
				troncos.append(Transform3D(Basis().scaled(Vector3(esc, esc, esc)), pos + Vector3.UP * 1.4 * esc))
				copas.append(Transform3D(Basis().scaled(Vector3(esc, esc, esc)), pos + Vector3.UP * 4.6 * esc))
				cores_copa.append(Color(0.1, rng.randf_range(0.3, 0.48), 0.16))
			if rng.randf() < 0.3 * densidade:
				var lat2: float = lado * rng.randf_range(8.0, 30.0)
				var esc2: float = rng.randf_range(0.5, 2.2)
				var pp: Vector3 = pista.pos_em(d, lat2)
				if dist_estrada(pp.x, pp.z) > 7.0 + esc2:
					pp.y = altura_terreno(pp.x, pp.z)
					pedras.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(esc2, esc2 * 0.7, esc2)), pp))
		d += rng.randf_range(14.0, 26.0)
	var tronco_mesh := CylinderMesh.new()
	tronco_mesh.top_radius = 0.14; tronco_mesh.bottom_radius = 0.22; tronco_mesh.height = 2.8; tronco_mesh.radial_segments = 6
	add_child(multimesh(tronco_mesh, material_pbr(Color(0.32, 0.22, 0.14), 0.95, 0.0, 97, 0.15, 2.0), troncos, [], false))
	var copa_mesh := CylinderMesh.new()
	copa_mesh.top_radius = 0.05; copa_mesh.bottom_radius = 1.7; copa_mesh.height = 5.6; copa_mesh.radial_segments = 8
	var mat_copa := material_simples(Color(1, 1, 1), 0.92)
	mat_copa.vertex_color_use_as_albedo = true
	add_child(multimesh(copa_mesh, mat_copa, copas, cores_copa))
	var pedra_mesh := SphereMesh.new()
	pedra_mesh.radius = 1.0; pedra_mesh.height = 2.0; pedra_mesh.radial_segments = 8; pedra_mesh.rings = 5
	add_child(multimesh(pedra_mesh, material_pbr(Color(0.42, 0.42, 0.44), 0.9, 0.0, 109, 0.1, 2.0), pedras, [], false))

func _montanhas(comp: float) -> void:
	var mat := material_simples(Color(0.17, 0.27, 0.25), 0.95)
	for i in 14:
		var dist_m: float = i * comp / 13.0
		for lado in [-1.0, 1.0]:
			var mont := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = rng.randf_range(4.0, 18.0); cone.bottom_radius = rng.randf_range(90.0, 160.0)
			cone.height = rng.randf_range(90.0, 170.0); cone.radial_segments = 7; cone.rings = 1
			mont.mesh = cone
			mont.material_override = mat
			mont.position = pista.pos_em(dist_m, lado * rng.randf_range(230.0, 340.0), -40.0)
			if not _longe_da_estrada(mont.position, cone.bottom_radius + 40.0):
				mont.free()
				continue
			mont.rotation.y = rng.randf() * TAU
			mont.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mont)

func _nuvens(comp: float) -> void:
	var mat_nuvem := material_simples(Color(1, 1, 1, 0.85), 1.0)
	mat_nuvem.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_nuvem.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in int(perfil.get("nuvens", 8)):
		var nuvem := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = rng.randf_range(14.0, 26.0); esfera.height = esfera.radius * 0.7
		esfera.radial_segments = 12; esfera.rings = 6
		nuvem.mesh = esfera
		nuvem.material_override = mat_nuvem
		nuvem.position = pista.pos_em(rng.randf() * comp, rng.randf_range(-160.0, 160.0), rng.randf_range(70.0, 110.0))
		nuvem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nuvem)

## Placa de velocidade uns 70 m antes de cada curva fechada e setas (chevrons) do lado de fora dela.
func _placas(comp: float) -> void:
	var mat := material_simples(Color(0.95, 0.55, 0.08), 0.5, 0.0, 0.35)
	var mat_poste := material_simples(Color(0.5, 0.52, 0.55), 0.5, 0.6)
	var mat_branco := material_simples(Color(0.96, 0.96, 0.94), 0.5, 0.0, 0.15)
	for c in pista.curvas:
		if c["raio"] > 45.0:
			continue
		var d_placa: float = maxf(c["inicio"] - 70.0, 20.0)
		var base: Basis = pista.base_em(d_placa)
		var poste := caixa(Vector3(0.1, 2.2, 0.1), mat_poste, self)
		poste.global_transform = Transform3D(base, pista.pos_em(d_placa, Dados.LARGURA + 1.4, 1.1))
		var disco := caixa(Vector3(1.1, 1.1, 0.06), mat_branco, self)
		disco.global_transform = Transform3D(base, pista.pos_em(d_placa, Dados.LARGURA + 1.4, 2.5) - pista.tangente_em(d_placa) * 0.06)
		var numero := Label3D.new()
		numero.text = str(c["kmh"])
		numero.font_size = 96
		numero.pixel_size = 0.006
		numero.modulate = Color(0.1, 0.1, 0.12)
		numero.outline_size = 0
		add_child(numero)
		numero.global_transform = Transform3D(base, pista.pos_em(d_placa, Dados.LARGURA + 1.4, 2.5) - pista.tangente_em(d_placa) * 0.12)
		# setas do lado de fora
		var fora: float = -float(c["lado"])
		var d: float = c["inicio"]
		while d < c["fim"]:
			var seta := caixa(Vector3(0.9, 0.6, 0.06), mat, self)
			seta.global_transform = Transform3D(pista.base_em(d), pista.pos_em(d, fora * (Dados.LARGURA + 1.3), 1.25))
			d += 9.0

func _cones(comp: float) -> void:
	var cones: Array = []
	var d: float = 220.0
	while d < comp - 120.0:
		if absf(pista.curvatura_em(d)) > 1.0 / 60.0:
			d += 30.0
			continue
		var lat: float = rng.randf_range(-3.2, 3.2)
		obstaculos.append({"s": d, "lateral": lat})
		cones.append(Transform3D(Basis(), pista.pos_em(d, lat, 0.32)))
		d += rng.randf_range(150.0, 300.0)
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.05; cone_mesh.bottom_radius = 0.3; cone_mesh.height = 0.65; cone_mesh.radial_segments = 10
	add_child(multimesh(cone_mesh, material_simples(Color(0.95, 0.4, 0.08), 0.6, 0.0, 0.2), cones))
