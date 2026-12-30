class_name Mundo
extends Node3D
## Monta a serra: encostas, asfalto, faixas, guard-rail, árvores, pedras, montanhas, nuvens, placas, cones e portais.
## Tudo gerado por código. As texturas de ruído ficam guardadas e são reaproveitadas entre serras.

static var _texturas: Dictionary = {}
static var _materiais: Dictionary = {}

var pista: Pista
var perfil: Dictionary
var obstaculos: Array = []
var rng := RandomNumberGenerator.new()

static func limpar_cache() -> void:
	_texturas.clear()
	_materiais.clear()

func construir(p: Pista, com_cones: bool, com_portais: bool, perfil_qualidade: Dictionary) -> void:
	pista = p
	perfil = perfil_qualidade
	obstaculos.clear()
	rng.seed = int(pista.cfg["seed"])
	var comp: float = pista.comprimento
	add_child(fita([-160.0, -45.0, -13.0, -5.6], [-70.0, -16.0, -1.4, -0.05], material_pbr(Color(0.11, 0.27, 0.11), 0.95, 0.0, 31, 0.03, 6.0), 14.0, 0.02))
	add_child(fita([5.6, 13.0, 45.0, 160.0], [-0.05, -1.4, -16.0, -70.0], material_pbr(Color(0.13, 0.29, 0.12), 0.95, 0.0, 47, 0.03, 6.0), 14.0, 0.02))
	add_child(fita([-5.6, -Dados.LARGURA, Dados.LARGURA, 5.6], [-0.04, 0.0, 0.0, -0.04], material_pbr(Color(0.32, 0.27, 0.2), 0.98, 0.0, 59, 0.1, 3.0), 10.0, 0.05))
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

func fita(offsets: Array, alturas: Array, mat: Material, passo: float = 10.0, uv_v: float = 0.08) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = int(pista.comprimento / passo)
	for i in n:
		var s0: float = i * passo
		var s1: float = (i + 1) * passo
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
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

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
	var d: float = 0.0
	while d < comp:
		for lado in [-1.0, 1.0]:
			postes.append(Transform3D(pista.base_em(d), pista.pos_em(d, lado * (Dados.LARGURA + 0.7), 0.45)))
		d += 12.0
	var poste_mesh := BoxMesh.new()
	poste_mesh.size = Vector3(0.14, 0.9, 0.14)
	add_child(multimesh(poste_mesh, material_simples(Color(0.45, 0.47, 0.5), 0.45, 0.8), postes))
	for lado in [-1.0, 1.0]:
		var mat_trilho := material_pbr(Color(0.62, 0.65, 0.68), 0.35, 0.85, 83, 0.2, 2.0)
		mat_trilho.cull_mode = BaseMaterial3D.CULL_DISABLED
		add_child(fita([lado * (Dados.LARGURA + 0.72), lado * (Dados.LARGURA + 0.72)], [0.55, 0.85], mat_trilho, 10.0, 0.05))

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
				var lat: float = lado * rng.randf_range(9.0, 42.0)
				var alt: float = -absf(lat) * 0.28 + rng.randf_range(-1.0, 1.0)
				var esc: float = rng.randf_range(0.8, 1.7)
				var pos: Vector3 = pista.pos_em(d + rng.randf_range(-5.0, 5.0), lat, alt)
				troncos.append(Transform3D(Basis().scaled(Vector3(esc, esc, esc)), pos + Vector3.UP * 1.4 * esc))
				copas.append(Transform3D(Basis().scaled(Vector3(esc, esc, esc)), pos + Vector3.UP * 4.6 * esc))
				cores_copa.append(Color(0.1, rng.randf_range(0.3, 0.48), 0.16))
			if rng.randf() < 0.3 * densidade:
				var lat2: float = lado * rng.randf_range(7.0, 24.0)
				var esc2: float = rng.randf_range(0.5, 2.2)
				pedras.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(esc2, esc2 * 0.7, esc2)), pista.pos_em(d, lat2, -absf(lat2) * 0.22)))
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

func _placas(comp: float) -> void:
	var mat := material_simples(Color(0.95, 0.55, 0.08), 0.5, 0.0, 0.35)
	var d: float = 120.0
	while d < comp - 60.0:
		var k: float = pista.curvatura_em(d)
		if absf(k) > 0.0016:
			var lado: float = -signf(k)
			var placa := caixa(Vector3(1.5, 0.8, 0.08), mat, self)
			placa.global_transform = Transform3D(pista.base_em(d), pista.pos_em(d, lado * (Dados.LARGURA + 1.6), 1.3))
			d += 90.0
		else:
			d += 40.0

func _cones(comp: float) -> void:
	var cones: Array = []
	var d: float = 220.0
	while d < comp - 120.0:
		var lat: float = rng.randf_range(-3.2, 3.2)
		obstaculos.append({"s": d, "lateral": lat})
		cones.append(Transform3D(Basis(), pista.pos_em(d, lat, 0.32)))
		d += rng.randf_range(150.0, 300.0)
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.05; cone_mesh.bottom_radius = 0.3; cone_mesh.height = 0.65; cone_mesh.radial_segments = 10
	add_child(multimesh(cone_mesh, material_simples(Color(0.95, 0.4, 0.08), 0.6, 0.0, 0.2), cones))
