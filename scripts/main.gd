extends Node3D
const SERRAS:= [
	{"nome": "Graciosa · PR", "comprimento": 2800.0, "curva": 55.0, "freq": 0.0045, "queda": 190.0, "aclive": 14.0, "nevoa": Color(0.72, 0.8, 0.88), "seed": 11},
	{"nome": "Rio do Rastro · SC", "comprimento": 3200.0, "curva": 80.0, "freq": 0.006, "queda": 300.0, "aclive": 8.0, "nevoa": Color(0.68, 0.78, 0.9), "seed": 23},
	{"nome": "Corvo Branco · SC", "comprimento": 3000.0, "curva": 70.0, "freq": 0.0055, "queda": 260.0, "aclive": 18.0, "nevoa": Color(0.75, 0.8, 0.85), "seed": 37},
	{"nome": "Serra do Mar · SP", "comprimento": 3400.0, "curva": 60.0, "freq": 0.004, "queda": 240.0, "aclive": 22.0, "nevoa": Color(0.7, 0.82, 0.86), "seed": 41},
	{"nome": "Estrada Real · MG", "comprimento": 3600.0, "curva": 48.0, "freq": 0.0035, "queda": 210.0, "aclive": 46.0, "nevoa": Color(0.85, 0.8, 0.7), "seed": 53},
]
const MODOS:= ["Contra o tempo", "Duelo", "Carreira", "Treino", "Estrada infinita"]
const LARGURA:= 4.5
var serra_idx:= 0
var modo_idx:= 0
var estado:= "menu"
var tempo:= 0.0
var contagem:= 0.0
var relogio:= 0.0
var checkpoint:= 0
var volta:= 1
var distancia_total:= 0.0
var pontos:= 0
var desbloqueadas:= 1
var recordes:= {}
var s:= 0.0
var lateral:= 0.0
var lateral_vel:= 0.0
var velocidade:= 0.0
var direcao:= 0.0
var tuck_amt:= 0.0
var slide_amt:= 0.0
var remada_fase:= 0.0
var remando:= false
var tremor:= 0.0
var rival_s:= 0.0
var rival_vel:= 0.0
var rival_lateral:= 1.8
var toque:= {"esq": false, "dir": false, "freio": false, "tuck": false, "impulso": false}
var arrasto:= 0.0
var usar_inclinacao:= false
var inclinacao_neutra:= 0.0
var inclinacao_calibrada:= false
var mundo: Node3D
var camera: Camera3D
var sol: DirectionalLight3D
var rider:= {}
var rival:= {}
var obstaculos: Array = []
var rng:= RandomNumberGenerator.new()
var hud_vel: Label
var hud_info: Label
var hud_centro: Label
var hud_modo: Label
var painel_menu: PanelContainer
var botoes_toque: Control
var opt_modo: OptionButton
var opt_serra: OptionButton
var lbl_recorde: Label
var barra_progresso: ProgressBar
func serra() -> Dictionary:
	return SERRAS[serra_idx]
func textura_ruido(seed_v: int, freq: float, escuro: Color, claro: Color, normal_map:= false) -> NoiseTexture2D:
	var ruido:= FastNoiseLite.new()
	ruido.seed = seed_v
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = freq
	ruido.fractal_octaves = 4
	var tex:= NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = ruido
	if normal_map:
		tex.as_normal_map = true
		tex.bump_strength = 1.2
	else:
		var grad:= Gradient.new()
		grad.set_color(0, escuro)
		grad.set_color(1, claro)
		tex.color_ramp = grad
	return tex
var cache_materiais:= {}
func material_pbr(cor: Color, rugosidade: float, metalico:= 0.0, seed_v:= 7, freq:= 0.08, escala_uv:= 1.0) -> StandardMaterial3D:
	var chave:= "%s|%f|%f|%d|%f|%f" % [cor, rugosidade, metalico, seed_v, freq, escala_uv]
	if cache_materiais.has(chave):
		return cache_materiais[chave]
	var m:= StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = textura_ruido(seed_v, freq, cor.darkened(0.22), cor.lightened(0.15))
	m.normal_enabled = true
	m.normal_texture = textura_ruido(seed_v + 100, freq * 1.6, Color.BLACK, Color.WHITE, true)
	m.normal_scale = 0.35
	m.roughness = rugosidade
	m.roughness_texture = textura_ruido(seed_v + 200, freq * 0.7, Color(0.72, 0.72, 0.72), Color(1.0, 1.0, 1.0))
	m.metallic = metalico
	m.metallic_specular = 0.12 if metalico < 0.1 else 0.6
	m.uv1_scale = Vector3(escala_uv, escala_uv, escala_uv)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cache_materiais[chave] = m
	return m
func material_simples(cor: Color, rugosidade:= 0.7, metalico:= 0.0, emissao:= 0.0) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metalico
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	return m
func centro_em(dist: float) -> Vector3:
	var cfg:= serra()
	var comp: float = cfg["comprimento"]
	var t:= clampf(dist / comp, 0.0, 1.0)
	var x: float = sin(dist * float(cfg["freq"])) * float(cfg["curva"]) + sin(dist * float(cfg["freq"]) * 2.7 + 1.3) * float(cfg["curva"]) * 0.35
	var y: float = -float(cfg["queda"]) * t + sin(t * PI * 4.0) * float(cfg["aclive"]) * sin(t * PI)
	return Vector3(x, y, -dist)
func tangente_em(dist: float) -> Vector3:
	return (centro_em(dist + 2.0) - centro_em(maxf(dist - 2.0, 0.0))).normalized()
func lado_em(dist: float) -> Vector3:
	var tg:= tangente_em(dist)
	return Vector3(-tg.z, 0.0, tg.x).normalized()
func pos_em(dist: float, lat: float, altura:= 0.0) -> Vector3:
	return centro_em(dist) + lado_em(dist) * lat + Vector3.UP * altura
func inclinacao_em(dist: float) -> float:
	return (centro_em(dist + 4.0).y - centro_em(maxf(dist - 4.0, 0.0)).y) / 8.0
func curvatura_em(dist: float) -> float:
	return (centro_em(dist + 12.0).x - 2.0 * centro_em(dist).x + centro_em(maxf(dist - 12.0, 0.0)).x) / 144.0
func fita(offsets: Array, alturas: Array, mat: Material, passo:= 10.0, uv_v:= 0.08) -> MeshInstance3D:
	var cfg:= serra()
	var comp: float = cfg["comprimento"]
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:= int(comp / passo)
	for i in n:
		var s0:= i * passo
		var s1:= (i + 1) * passo
		for j in offsets.size() - 1:
			var a:= pos_em(s0, offsets[j], alturas[j])
			var b:= pos_em(s0, offsets[j + 1], alturas[j + 1])
			var c:= pos_em(s1, offsets[j], alturas[j])
			var d:= pos_em(s1, offsets[j + 1], alturas[j + 1])
			st.set_uv(Vector2(0, s0 * uv_v)); st.add_vertex(a)
			st.set_uv(Vector2(0, s1 * uv_v)); st.add_vertex(c)
			st.set_uv(Vector2(1, s0 * uv_v)); st.add_vertex(b)
			st.set_uv(Vector2(1, s0 * uv_v)); st.add_vertex(b)
			st.set_uv(Vector2(0, s1 * uv_v)); st.add_vertex(c)
			st.set_uv(Vector2(1, s1 * uv_v)); st.add_vertex(d)
	st.generate_normals()
	var mi:= MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
func caixa(tam: Vector3, mat: Material, pos: Vector3, pai: Node3D) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	var mesh:= BoxMesh.new()
	mesh.size = tam
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi
func multimesh(mesh: Mesh, mat: Material, transforms: Array, cores: Array = []) -> MultiMeshInstance3D:
	var mm:= MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if cores.size() == transforms.size():
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if cores.size() == transforms.size():
			mm.set_instance_color(i, cores[i])
	var mmi:= MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mmi
func arco(dist: float, cor: Color, texto: String) -> void:
	var mat:= material_simples(Color(0.09, 0.08, 0.16), 0.4, 0.2, 0.25)
	for lado in [-1.0, 1.0]:
		var poste:= caixa(Vector3(0.35, 6.0, 0.35), mat, Vector3.ZERO, mundo)
		poste.global_transform = Transform3D(Basis.looking_at(tangente_em(dist), Vector3.UP), pos_em(dist, lado * (LARGURA + 0.8), 3.0))
	var faixa:= caixa(Vector3((LARGURA + 0.8) * 2.0, 0.95, 0.25), mat, Vector3.ZERO, mundo)
	faixa.global_transform = Transform3D(Basis.looking_at(tangente_em(dist), Vector3.UP), pos_em(dist, 0.0, 6.2))
	var rotulo:= Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 128
	rotulo.pixel_size = 0.01
	rotulo.modulate = cor.lightened(0.35)
	rotulo.outline_size = 16
	rotulo.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	mundo.add_child(rotulo)
	rotulo.global_transform = Transform3D(Basis.looking_at(tangente_em(dist), Vector3.UP), pos_em(dist, 0.0, 6.2) + tangente_em(dist) * -0.3)
func construir_mundo() -> void:
	if mundo:
		mundo.queue_free()
	mundo = Node3D.new()
	add_child(mundo)
	obstaculos.clear()
	rng.seed = serra()["seed"]
	var comp: float = serra()["comprimento"]
	mundo.add_child(fita([-160.0, -45.0, -13.0, -5.6], [-70.0, -16.0, -1.4, -0.05],
		material_pbr(Color(0.11, 0.27, 0.11), 0.95, 0.0, 31, 0.03, 6.0), 14.0, 0.02))
	mundo.add_child(fita([5.6, 13.0, 45.0, 160.0], [-0.05, -1.4, -16.0, -70.0],
		material_pbr(Color(0.13, 0.29, 0.12), 0.95, 0.0, 47, 0.03, 6.0), 14.0, 0.02))
	mundo.add_child(fita([-5.6, -LARGURA, LARGURA, 5.6], [-0.04, 0.0, 0.0, -0.04],
		material_pbr(Color(0.32, 0.27, 0.2), 0.98, 0.0, 59, 0.1, 3.0), 10.0, 0.05))
	mundo.add_child(fita([-LARGURA, LARGURA], [0.02, 0.02],
		material_pbr(Color(0.19, 0.19, 0.21), 0.88, 0.0, 71, 0.12, 1.0), 8.0, 0.16))
	for lado in [-1.0, 1.0]:
		mundo.add_child(fita([lado * (LARGURA - 0.35), lado * (LARGURA - 0.12)], [0.045, 0.045],
			material_simples(Color(0.92, 0.92, 0.9), 0.6), 10.0, 0.05))
	var postes: Array = []
	var d:= 0.0
	while d < comp:
		for lado in [-1.0, 1.0]:
			var base:= Basis.looking_at(tangente_em(d), Vector3.UP)
			postes.append(Transform3D(base, pos_em(d, lado * (LARGURA + 0.7), 0.45)))
		d += 12.0
	var poste_mesh:= BoxMesh.new()
	poste_mesh.size = Vector3(0.14, 0.9, 0.14)
	mundo.add_child(multimesh(poste_mesh, material_simples(Color(0.45, 0.47, 0.5), 0.45, 0.8), postes))
	for lado in [-1.0, 1.0]:
		var mat_trilho:= material_pbr(Color(0.62, 0.65, 0.68), 0.35, 0.85, 83, 0.2, 2.0)
		mat_trilho.cull_mode = BaseMaterial3D.CULL_DISABLED
		mundo.add_child(fita([lado * (LARGURA + 0.72), lado * (LARGURA + 0.72)], [0.55, 0.85],
			mat_trilho, 10.0, 0.05))
	var faixas: Array = []
	d = 6.0
	while d < comp:
		faixas.append(Transform3D(Basis.looking_at(tangente_em(d), Vector3.UP), pos_em(d, 0.0, 0.05)))
		d += 14.0
	var faixa_mesh:= BoxMesh.new()
	faixa_mesh.size = Vector3(0.18, 0.02, 3.2)
	mundo.add_child(multimesh(faixa_mesh, material_simples(Color(0.95, 0.75, 0.15), 0.6), faixas))
	var troncos: Array = []
	var copas: Array = []
	var cores_copa: Array = []
	var pedras: Array = []
	d = 15.0
	while d < comp:
		for lado in [-1.0, 1.0]:
			if rng.randf() < 0.82:
				var lat: float = lado * rng.randf_range(9.0, 42.0)
				var alt:= -absf(lat) * 0.28 + rng.randf_range(-1.0, 1.0)
				var esc:= rng.randf_range(0.8, 1.7)
				var pos:= pos_em(d + rng.randf_range(-5.0, 5.0), lat, alt)
				troncos.append(Transform3D(Basis().scaled(Vector3(esc, esc, esc)), pos + Vector3.UP * 1.4 * esc))
				copas.append(Transform3D(Basis().scaled(Vector3(esc, esc, esc)), pos + Vector3.UP * 4.6 * esc))
				cores_copa.append(Color(0.1, rng.randf_range(0.3, 0.48), 0.16))
			if rng.randf() < 0.3:
				var lat2: float = lado * rng.randf_range(7.0, 24.0)
				var esc2:= rng.randf_range(0.5, 2.2)
				pedras.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(esc2, esc2 * 0.7, esc2)),
					pos_em(d, lat2, -absf(lat2) * 0.22)))
		d += rng.randf_range(14.0, 26.0)
	var tronco_mesh:= CylinderMesh.new()
	tronco_mesh.top_radius = 0.14; tronco_mesh.bottom_radius = 0.22; tronco_mesh.height = 2.8
	mundo.add_child(multimesh(tronco_mesh, material_pbr(Color(0.32, 0.22, 0.14), 0.95, 0.0, 97, 0.15, 2.0), troncos))
	var copa_mesh:= CylinderMesh.new()
	copa_mesh.top_radius = 0.05; copa_mesh.bottom_radius = 1.7; copa_mesh.height = 5.6; copa_mesh.radial_segments = 9
	var mat_copa:= material_pbr(Color(0.14, 0.4, 0.18), 0.92, 0.0, 103, 0.14, 3.0)
	mat_copa.vertex_color_use_as_albedo = false
	mundo.add_child(multimesh(copa_mesh, mat_copa, copas, cores_copa))
	var pedra_mesh:= SphereMesh.new()
	pedra_mesh.radius = 1.0; pedra_mesh.height = 2.0; pedra_mesh.radial_segments = 9; pedra_mesh.rings = 6
	mundo.add_child(multimesh(pedra_mesh, material_pbr(Color(0.42, 0.42, 0.44), 0.9, 0.0, 109, 0.1, 2.0), pedras))
	for i in 14:
		var dist_m:= i * comp / 13.0
		for lado in [-1.0, 1.0]:
			var mont:= MeshInstance3D.new()
			var cone:= CylinderMesh.new()
			cone.top_radius = 2.0; cone.bottom_radius = rng.randf_range(90.0, 160.0)
			cone.height = rng.randf_range(90.0, 170.0); cone.radial_segments = 8
			mont.mesh = cone
			mont.material_override = material_pbr(Color(0.15, 0.25, 0.23), 0.95, 0.0, 113, 0.02, 4.0)
			mont.position = pos_em(dist_m, lado * rng.randf_range(230.0, 340.0), -40.0)
			mont.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mundo.add_child(mont)
	for i in 10:
		var nuvem:= MeshInstance3D.new()
		var esfera:= SphereMesh.new()
		esfera.radius = rng.randf_range(14.0, 26.0); esfera.height = esfera.radius * 0.7
		nuvem.mesh = esfera
		var mat_nuvem:= material_simples(Color(1, 1, 1, 0.85), 1.0)
		mat_nuvem.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nuvem.material_override = mat_nuvem
		nuvem.position = pos_em(rng.randf() * comp, rng.randf_range(-160.0, 160.0), rng.randf_range(70.0, 110.0))
		nuvem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mundo.add_child(nuvem)
	d = 120.0
	while d < comp - 60.0:
		if absf(curvatura_em(d)) > 0.0016:
			var lado:= -signf(curvatura_em(d))
			var placa:= caixa(Vector3(1.5, 0.8, 0.08), material_simples(Color(0.95, 0.55, 0.08), 0.5, 0.0, 0.35), Vector3.ZERO, mundo)
			placa.global_transform = Transform3D(Basis.looking_at(tangente_em(d), Vector3.UP), pos_em(d, lado * (LARGURA + 1.6), 1.3))
			d += 90.0
		else:
			d += 40.0
	if MODOS[modo_idx] != "Treino":
		var cones: Array = []
		d = 220.0
		while d < comp - 120.0:
			var lat:= rng.randf_range(-3.2, 3.2)
			obstaculos.append({"s": d, "lateral": lat})
			cones.append(Transform3D(Basis(), pos_em(d, lat, 0.32)))
			d += rng.randf_range(150.0, 300.0)
		var cone_mesh:= CylinderMesh.new()
		cone_mesh.top_radius = 0.05; cone_mesh.bottom_radius = 0.3; cone_mesh.height = 0.65
		mundo.add_child(multimesh(cone_mesh, material_simples(Color(0.95, 0.4, 0.08), 0.6, 0.0, 0.2), cones))
	arco(8.0, Color(0.93, 0.44, 0.84), serra()["nome"])
	arco(comp - 8.0, Color(0.2, 0.85, 0.5), "CHEGADA")
	if MODOS[modo_idx] == "Contra o tempo":
		for i in range(1, 4):
			arco(comp * i / 4.0, Color(0.3, 0.65, 1.0), "+10s")
func capsula(raio: float, altura: float, mat: Material, pai: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	var mesh:= CapsuleMesh.new()
	mesh.radius = raio
	mesh.height = altura
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi
func criar_rider(cor_camisa: Color, cor_capacete: Color) -> Dictionary:
	var raiz:= Node3D.new()
	add_child(raiz)
	var pele:= material_pbr(Color(0.76, 0.55, 0.4), 0.65, 0.0, 127, 0.2, 2.0)
	var camisa:= material_pbr(cor_camisa, 0.85, 0.0, 131, 0.18, 3.0)
	var calca:= material_pbr(Color(0.13, 0.14, 0.2), 0.9, 0.0, 137, 0.18, 3.0)
	var capacete_mat:= material_pbr(cor_capacete, 0.22, 0.1, 139, 0.1, 1.0)
	var madeira:= material_pbr(Color(0.62, 0.42, 0.22), 0.55, 0.0, 149, 0.12, 2.0)
	var preto:= material_simples(Color(0.08, 0.08, 0.1), 0.5)
	var shape:= Node3D.new()
	raiz.add_child(shape)
	var deck:= caixa(Vector3(0.26, 0.035, 1.02), madeira, Vector3(0, 0.11, 0), shape)
	deck.material_override = madeira
	caixa(Vector3(0.24, 0.012, 0.98), preto, Vector3(0, 0.135, 0), shape)
	var rodas: Array = []
	for zz in [-0.34, 0.34]:
		caixa(Vector3(0.24, 0.05, 0.08), material_simples(Color(0.6, 0.62, 0.65), 0.35, 0.85), Vector3(0, 0.075, zz), shape)
		for xx in [-0.13, 0.13]:
			var roda:= MeshInstance3D.new()
			var cil:= CylinderMesh.new()
			cil.top_radius = 0.038; cil.bottom_radius = 0.038; cil.height = 0.032
			roda.mesh = cil
			roda.material_override = material_simples(Color(0.92, 0.9, 0.85), 0.4)
			roda.rotation_degrees.z = 90.0
			roda.position = Vector3(xx, 0.038, zz)
			shape.add_child(roda)
			rodas.append(roda)
	var quadril:= Node3D.new()
	quadril.position = Vector3(0, 0.92, 0)
	raiz.add_child(quadril)
	capsula(0.17, 0.42, calca, quadril, Vector3(0, 0.02, 0)).rotation_degrees.x = 8.0
	var tronco:= Node3D.new()
	tronco.position = Vector3(0, 0.18, 0)
	quadril.add_child(tronco)
	capsula(0.19, 0.62, camisa, tronco, Vector3(0, 0.3, 0))
	var cabeca:= Node3D.new()
	cabeca.position = Vector3(0, 0.72, 0)
	tronco.add_child(cabeca)
	var rosto:= MeshInstance3D.new()
	var esfera:= SphereMesh.new()
	esfera.radius = 0.14; esfera.height = 0.28
	rosto.mesh = esfera
	rosto.material_override = pele
	cabeca.add_child(rosto)
	var capacete:= MeshInstance3D.new()
	var esfera_cap:= SphereMesh.new()
	esfera_cap.radius = 0.165; esfera_cap.height = 0.3
	capacete.mesh = esfera_cap
	capacete.material_override = capacete_mat
	capacete.position = Vector3(0, 0.045, 0.01)
	capacete.scale = Vector3(1.0, 0.88, 1.05)
	cabeca.add_child(capacete)
	var viseira:= caixa(Vector3(0.2, 0.07, 0.03),
		material_pbr(Color(0.1, 0.12, 0.2), 0.05, 0.9, 151, 0.1, 1.0), Vector3(0, 0.02, -0.14), cabeca)
	viseira.rotation_degrees.x = -12.0
	var bracos:= {}
	for nome in ["esq", "dir"]:
		var sinal:= -1.0 if nome == "esq" else 1.0
		var ombro:= Node3D.new()
		ombro.position = Vector3(sinal * 0.24, 0.52, 0)
		tronco.add_child(ombro)
		capsula(0.065, 0.4, camisa, ombro, Vector3(0, -0.17, 0))
		var cotovelo:= Node3D.new()
		cotovelo.position = Vector3(0, -0.34, 0)
		ombro.add_child(cotovelo)
		capsula(0.055, 0.38, pele, cotovelo, Vector3(0, -0.16, 0))
		capsula(0.06, 0.14, preto, cotovelo, Vector3(0, -0.36, 0))
		bracos[nome] = {"ombro": ombro, "cotovelo": cotovelo}
	var pernas:= {}
	for nome in ["frente", "tras"]:
		var z:= -0.3 if nome == "frente" else 0.3
		var coxa:= Node3D.new()
		coxa.position = Vector3(0.02 if nome == "frente" else -0.02, -0.05, z * 0.35)
		quadril.add_child(coxa)
		capsula(0.085, 0.48, calca, coxa, Vector3(0, -0.2, 0))
		var joelho:= Node3D.new()
		joelho.position = Vector3(0, -0.42, 0)
		coxa.add_child(joelho)
		capsula(0.07, 0.46, calca, joelho, Vector3(0, -0.19, 0))
		caixa(Vector3(0.11, 0.07, 0.3), preto, Vector3(0, -0.42, -0.04), joelho)
		pernas[nome] = {"coxa": coxa, "joelho": joelho}
	var particulas:= GPUParticles3D.new()
	particulas.amount = 42
	particulas.lifetime = 0.55
	particulas.emitting = false
	var processo:= ParticleProcessMaterial.new()
	processo.direction = Vector3(0, 1, 1)
	processo.spread = 35.0
	processo.initial_velocity_min = 1.2
	processo.initial_velocity_max = 3.2
	processo.gravity = Vector3(0, 1.6, 0)
	processo.scale_min = 0.12
	processo.scale_max = 0.3
	processo.color = Color(0.92, 0.92, 0.92, 0.55)
	particulas.process_material = processo
	var quad:= QuadMesh.new()
	quad.size = Vector2(0.32, 0.32)
	var mat_part:= material_simples(Color(1, 1, 1, 0.5), 1.0)
	mat_part.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_part.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat_part.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = mat_part
	particulas.draw_pass_1 = quad
	particulas.position = Vector3(0, 0.1, 0.35)
	raiz.add_child(particulas)
	return {"raiz": raiz, "shape": shape, "rodas": rodas, "quadril": quadril, "tronco": tronco,
		"cabeca": cabeca, "bracos": bracos, "pernas": pernas, "particulas": particulas}
func posar_rider(r: Dictionary, dt: float, vel: float, inclinacao: float) -> void:
	var quadril: Node3D = r["quadril"]
	var tronco: Node3D = r["tronco"]
	var shape: Node3D = r["shape"]
	quadril.position.y = lerpf(quadril.position.y, 0.92 - tuck_amt * 0.34 - slide_amt * 0.2, dt * 8.0)
	quadril.rotation.z = lerpf(quadril.rotation.z, -inclinacao * 0.38, dt * 7.0)
	tronco.rotation.x = lerpf(tronco.rotation.x, 0.22 + tuck_amt * 0.75 + slide_amt * 0.3, dt * 7.0)
	tronco.rotation.y = lerpf(tronco.rotation.y, -0.5 - slide_amt * 0.7 + (sin(remada_fase * TAU) * 0.18 if remando else 0.0), dt * 8.0)
	shape.rotation.z = lerpf(shape.rotation.z, -inclinacao * 0.45, dt * 8.0)
	shape.rotation.y = lerpf(shape.rotation.y, slide_amt * 0.85 * signf(direcao if absf(direcao) > 0.05 else 1.0), dt * 8.0)
	for roda in r["rodas"]:
		roda.rotate_object_local(Vector3.UP, -vel * dt / 0.038)
	var frente: Dictionary = r["pernas"]["frente"]
	var tras: Dictionary = r["pernas"]["tras"]
	frente["coxa"].rotation.x = lerpf(frente["coxa"].rotation.x, -0.55 - tuck_amt * 0.7, dt * 8.0)
	frente["joelho"].rotation.x = lerpf(frente["joelho"].rotation.x, 0.85 + tuck_amt * 0.9, dt * 8.0)
	if remando:
		var ciclo:= sin(remada_fase * TAU)
		tras["coxa"].rotation.x = 0.35 + ciclo * 0.75
		tras["joelho"].rotation.x = 0.5 + maxf(-ciclo, 0.0) * 0.9
	else:
		tras["coxa"].rotation.x = lerpf(tras["coxa"].rotation.x, 0.42 + tuck_amt * 0.55, dt * 8.0)
		tras["joelho"].rotation.x = lerpf(tras["joelho"].rotation.x, 0.8 + tuck_amt * 0.95, dt * 8.0)
	for nome in ["esq", "dir"]:
		var sinal:= -1.0 if nome == "esq" else 1.0
		var braco: Dictionary = r["bracos"][nome]
		var alvo_z:= sinal * (0.55 + absf(inclinacao) * 0.5) * (1.0 - tuck_amt * 0.75)
		var alvo_x:= tuck_amt * 1.15 + (slide_amt * 0.9 if nome == "dir" else -slide_amt * 0.4)
		braco["ombro"].rotation.z = lerpf(braco["ombro"].rotation.z, alvo_z, dt * 7.0)
		braco["ombro"].rotation.x = lerpf(braco["ombro"].rotation.x, alvo_x, dt * 7.0)
		braco["cotovelo"].rotation.x = lerpf(braco["cotovelo"].rotation.x, -0.35 - tuck_amt * 0.5, dt * 7.0)
	r["particulas"].emitting = slide_amt > 0.35 and vel > 8.0
func montar_ambiente() -> void:
	var ceu_mat:= ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color(0.22, 0.45, 0.78)
	ceu_mat.sky_horizon_color = Color(0.85, 0.78, 0.66)
	ceu_mat.ground_bottom_color = Color(0.24, 0.34, 0.22)
	ceu_mat.ground_horizon_color = Color(0.62, 0.68, 0.58)
	ceu_mat.sun_angle_max = 18.0
	var ceu:= Sky.new()
	ceu.sky_material = ceu_mat
	var env:= Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.fog_enabled = true
	env.fog_light_color = serra()["nevoa"]
	env.fog_density = 0.00035
	env.fog_sky_affect = 0.55
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var we:= WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.88, 0.72)
	sol.light_energy = 1.4
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.directional_shadow_max_distance = 260.0
	sol.shadow_blur = 1.4
	sol.shadow_bias = 0.08
	sol.shadow_normal_bias = 2.2
	sol.rotation_degrees = Vector3(-42.0, -128.0, 0.0)
	add_child(sol)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.far = 1400.0
	camera.near = 0.08
	add_child(camera)
func rotulo(texto: String, tamanho: int, pai: Node) -> Label:
	var l:= Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	pai.add_child(l)
	return l
func botao_toque(texto: String, chave: String, pai: Node) -> Button:
	var b:= Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(92, 92)
	b.add_theme_font_size_override("font_size", 24 if texto.length() > 2 else 34)
	b.modulate = Color(1, 1, 1, 0.88)
	b.button_down.connect(func () -> void: toque[chave] = true)
	b.button_up.connect(func () -> void: toque[chave] = false)
	pai.add_child(b)
	return b
func montar_ui() -> void:
	var camada:= CanvasLayer.new()
	add_child(camada)
	var topo:= HBoxContainer.new()
	topo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	topo.offset_left = 18; topo.offset_right = -18; topo.offset_top = 14
	topo.add_theme_constant_override("separation", 24)
	camada.add_child(topo)
	hud_vel = rotulo("0 km/h", 46, topo)
	hud_info = rotulo("", 30, topo)
	hud_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	barra_progresso = ProgressBar.new()
	barra_progresso.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra_progresso.offset_left = 18; barra_progresso.offset_right = -18
	barra_progresso.offset_top = 86; barra_progresso.offset_bottom = 98
	barra_progresso.max_value = 1000.0
	barra_progresso.show_percentage = false
	camada.add_child(barra_progresso)
	hud_centro = rotulo("", 72, camada)
	hud_centro.set_anchors_preset(Control.PRESET_CENTER)
	hud_centro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_centro.position = Vector2(-260, -160)
	hud_centro.size = Vector2(520, 120)
	hud_modo = rotulo("", 26, camada)
	hud_modo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_modo.offset_top = 108
	hud_modo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botoes_toque = Control.new()
	botoes_toque.set_anchors_preset(Control.PRESET_FULL_RECT)
	botoes_toque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(botoes_toque)
	var esquerda:= HBoxContainer.new()
	esquerda.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	esquerda.position = Vector2(16, -128)
	esquerda.add_theme_constant_override("separation", 14)
	botoes_toque.add_child(esquerda)
	botao_toque("◀", "esq", esquerda)
	botao_toque("▶", "dir", esquerda)
	var direita:= HBoxContainer.new()
	direita.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	direita.position = Vector2(-316, -128)
	direita.add_theme_constant_override("separation", 14)
	botoes_toque.add_child(direita)
	botao_toque("REMAR", "impulso", direita)
	botao_toque("TUCK", "tuck", direita)
	botao_toque("FREIO", "freio", direita)
	var btn_menu:= Button.new()
	btn_menu.text = "Menu"
	btn_menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_menu.position = Vector2(-118, 120)
	btn_menu.custom_minimum_size = Vector2(100, 48)
	btn_menu.pressed.connect(voltar_menu)
	camada.add_child(btn_menu)
	botoes_toque.visible = false
	painel_menu = PanelContainer.new()
	painel_menu.set_anchors_preset(Control.PRESET_CENTER)
	painel_menu.position = Vector2(-300, -430)
	painel_menu.size = Vector2(600, 860)
	var estilo:= StyleBoxFlat.new()
	estilo.bg_color = Color(0.06, 0.05, 0.12, 0.9)
	estilo.corner_radius_top_left = 24; estilo.corner_radius_top_right = 24
	estilo.corner_radius_bottom_left = 24; estilo.corner_radius_bottom_right = 24
	estilo.content_margin_left = 28; estilo.content_margin_right = 28
	estilo.content_margin_top = 24; estilo.content_margin_bottom = 24
	painel_menu.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel_menu)
	var caixa_menu:= VBoxContainer.new()
	caixa_menu.add_theme_constant_override("separation", 18)
	painel_menu.add_child(caixa_menu)
	var titulo:= rotulo("Longboard Serra", 52, caixa_menu)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub:= rotulo("Vetorial Tech · serras brasileiras", 26, caixa_menu)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo("Modo de jogo", 28, caixa_menu)
	opt_modo = OptionButton.new()
	opt_modo.custom_minimum_size = Vector2(0, 64)
	opt_modo.add_theme_font_size_override("font_size", 30)
	for m in MODOS:
		opt_modo.add_item(m)
	opt_modo.item_selected.connect(func (i: int) -> void: modo_idx = i; atualizar_recorde())
	caixa_menu.add_child(opt_modo)
	rotulo("Serra", 28, caixa_menu)
	opt_serra = OptionButton.new()
	opt_serra.custom_minimum_size = Vector2(0, 64)
	opt_serra.add_theme_font_size_override("font_size", 30)
	for i in SERRAS.size():
		opt_serra.add_item(SERRAS[i]["nome"], i)
	opt_serra.item_selected.connect(func (i: int) -> void:
		serra_idx = i
		construir_mundo()
		atualizar_recorde())
	caixa_menu.add_child(opt_serra)
	var chk:= CheckBox.new()
	chk.text = "Inclinar o celular pra virar"
	chk.add_theme_font_size_override("font_size", 28)
	chk.toggled.connect(func (ligado: bool) -> void:
		usar_inclinacao = ligado
		inclinacao_calibrada = false)
	caixa_menu.add_child(chk)
	lbl_recorde = rotulo("", 26, caixa_menu)
	var btn_largar:= Button.new()
	btn_largar.text = "▶  LARGAR"
	btn_largar.custom_minimum_size = Vector2(0, 96)
	btn_largar.add_theme_font_size_override("font_size", 42)
	btn_largar.pressed.connect(largar)
	caixa_menu.add_child(btn_largar)
	rotulo("◀ ▶ ou arrastar/inclinar: virar\nTUCK velocidade · FREIO slide · REMAR impulso\nTeclado: setas, baixo freio, cima tuck, espaço remar", 25, caixa_menu)
func atualizar_recorde() -> void:
	var chave:= "%d_%d" % [modo_idx, serra_idx]
	if recordes.has(chave):
		lbl_recorde.text = "Recorde: %s" % formatar_tempo(recordes[chave])
	else:
		lbl_recorde.text = "Sem recorde ainda nesta serra/modo."
	if MODOS[modo_idx] == "Carreira":
		lbl_recorde.text += "\nCarreira: %d/5 serras liberadas" % desbloqueadas
func formatar_tempo(seg: float) -> String:
	var m:= int(seg) / 60
	var s2:= seg - m * 60.0
	return "%d:%05.2f" % [m, s2]
func carregar_save() -> void:
	var cfg:= ConfigFile.new()
	if cfg.load("user://longboard_serra.cfg") == OK:
		desbloqueadas = int(cfg.get_value("carreira", "desbloqueadas", 1))
		recordes = cfg.get_value("recordes", "tempos", {})
func salvar() -> void:
	var cfg:= ConfigFile.new()
	cfg.set_value("carreira", "desbloqueadas", desbloqueadas)
	cfg.set_value("recordes", "tempos", recordes)
	cfg.save("user://longboard_serra.cfg")
func _ready() -> void:
	carregar_save()
	montar_ambiente()
	construir_mundo()
	rider = criar_rider(Color(0.93, 0.44, 0.84), Color(0.95, 0.95, 0.97))
	rival = criar_rider(Color(0.15, 0.75, 0.9), Color(0.1, 0.12, 0.2))
	rival["raiz"].visible = false
	montar_ui()
	atualizar_recorde()
	posicionar_rider(0.0)
func voltar_menu() -> void:
	estado = "menu"
	painel_menu.visible = true
	botoes_toque.visible = false
	rival["raiz"].visible = false
	s = 0.0; lateral = 0.0; velocidade = 0.0
	posicionar_rider(0.0)
	hud_centro.text = ""
	atualizar_recorde()
func largar() -> void:
	if MODOS[modo_idx] == "Carreira" and serra_idx >= desbloqueadas:
		hud_centro.text = "Serra bloqueada!\nVença a anterior na Carreira."
		return
	construir_mundo()
	s = 0.0; lateral = 0.0; lateral_vel = 0.0; velocidade = 0.0
	tempo = 0.0; pontos = 0; volta = 1; distancia_total = 0.0
	checkpoint = 0
	relogio = serra()["comprimento"] / 17.0
	rival_s = 0.0; rival_vel = 0.0; rival_lateral = 1.8
	rival["raiz"].visible = MODOS[modo_idx] == "Duelo"
	inclinacao_calibrada = false
	estado = "contagem"
	contagem = 3.2
	painel_menu.visible = false
	botoes_toque.visible = true
	hud_modo.text = "%s · %s" % [MODOS[modo_idx], serra()["nome"]]
	posicionar_rider(0.0)
func terminar(venceu: bool, motivo: String) -> void:
	estado = "fim"
	botoes_toque.visible = false
	var chave:= "%d_%d" % [modo_idx, serra_idx]
	var novo_recorde:= false
	if venceu and MODOS[modo_idx] != "Estrada infinita":
		if not recordes.has(chave) or tempo < float(recordes[chave]):
			recordes[chave] = tempo
			novo_recorde = true
	if venceu and MODOS[modo_idx] == "Carreira":
		desbloqueadas = maxi(desbloqueadas, mini(serra_idx + 2, SERRAS.size()))
	salvar()
	var medalha:= ""
	if venceu and MODOS[modo_idx] == "Carreira":
		var comp: float = serra()["comprimento"]
		if tempo < comp / 19.0: medalha = "Ouro!"
		elif tempo < comp / 15.5: medalha = "Prata!"
		else: medalha = "Bronze!"
	hud_centro.text = "%s\n%s  %s%s" % [motivo, formatar_tempo(tempo), medalha,
		"\nNovo recorde!" if novo_recorde else ""]
	await get_tree().create_timer(3.2).timeout
	if estado == "fim":
		voltar_menu()
func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and estado == "descendo":
		arrasto = clampf(arrasto + event.relative.x * 0.012, -1.0, 1.0)
	if event is InputEventScreenTouch and not event.pressed:
		arrasto = 0.0
func ler_direcao(dt: float) -> float:
	var alvo:= 0.0
	if toque["esq"] or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		alvo -= 1.0
	if toque["dir"] or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		alvo += 1.0
	alvo += arrasto
	arrasto = move_toward(arrasto, 0.0, dt * 2.2)
	if usar_inclinacao:
		var acc:= Input.get_accelerometer()
		if acc.length() > 0.5:
			if not inclinacao_calibrada:
				inclinacao_neutra = acc.x
				inclinacao_calibrada = true
			var desvio:= acc.x - inclinacao_neutra
			if absf(desvio) > 0.45:
				alvo += clampf(desvio / 4.5, -1.0, 1.0)
	return clampf(alvo, -1.0, 1.0)
func posicionar_rider(dt: float) -> void:
	var pos:= pos_em(s, lateral, 0.02)
	var tg:= tangente_em(s)
	var base:= Basis.looking_at(tg, Vector3.UP)
	rider["raiz"].global_transform = Transform3D(base, pos)
	posar_rider(rider, maxf(dt, 0.001), velocidade, direcao)
	if rival["raiz"].visible:
		var rpos:= pos_em(rival_s, rival_lateral, 0.02)
		rival["raiz"].global_transform = Transform3D(Basis.looking_at(tangente_em(rival_s), Vector3.UP), rpos)
		posar_rider(rival, maxf(dt, 0.001), rival_vel, sin(rival_s * 0.01) * 0.4)
	var alvo_cam:= pos - tg * 8.6 + Vector3.UP * 4.1 + lado_em(s) * lateral * 0.35
	if dt > 0.0 and estado != "menu":
		camera.global_position = camera.global_position.lerp(alvo_cam, clampf(dt * 5.5, 0.0, 1.0))
	else:
		camera.global_position = alvo_cam
	var olhar:= pos + tg * 13.0 + Vector3.UP * 1.1
	if tremor > 0.01:
		olhar += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * tremor * 0.35
	camera.look_at(olhar, Vector3.UP)
	camera.fov = lerpf(camera.fov, 68.0 + clampf(velocidade / 32.0, 0.0, 1.0) * 15.0, clampf(dt * 3.0, 0.0, 1.0))
	sol.global_position = pos + Vector3(60, 90, 40)
func _process(dt: float) -> void:
	if estado == "menu":
		var t:= Time.get_ticks_msec() / 1000.0
		var centro:= pos_em(24.0, 0.0, 2.0)
		camera.global_position = centro + Vector3(sin(t * 0.12) * 17.0, 7.5, cos(t * 0.12) * 17.0)
		camera.look_at(centro + Vector3(0, 1.5, 0), Vector3.UP)
		posar_rider(rider, dt, 0.0, 0.0)
		return
	if estado == "contagem":
		contagem -= dt
		hud_centro.text = str(maxi(int(ceil(contagem)), 1)) if contagem > 0.2 else "VAI!"
		posicionar_rider(dt)
		if contagem <= 0.0:
			estado = "descendo"
			hud_centro.text = ""
		return
	if estado != "descendo":
		posicionar_rider(dt)
		return
	tempo += dt
	direcao = ler_direcao(dt)
	var freio: bool = toque["freio"] or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	var tuck: bool = toque["tuck"] or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	var impulso: bool = toque["impulso"] or Input.is_key_pressed(KEY_SPACE)
	tuck_amt = move_toward(tuck_amt, 1.0 if tuck else 0.0, dt * 4.5)
	var quer_slide:= freio and absf(direcao) > 0.45 and velocidade > 11.0
	slide_amt = move_toward(slide_amt, 1.0 if quer_slide else 0.0, dt * 6.0)
	var inclinacao:= inclinacao_em(s)
	var aceleracao:= -9.8 * inclinacao * 1.35
	var arrasto_coef:= lerpf(0.011, 0.0045, tuck_amt)
	aceleracao -= arrasto_coef * velocidade * velocidade
	aceleracao -= 0.12
	if freio:
		aceleracao -= lerpf(7.5, 3.2, slide_amt)
	remando = (impulso or inclinacao > 0.015) and velocidade < 14.0 and not freio
	if remando:
		remada_fase += dt * 1.55
		var pulso:= maxf(sin(remada_fase * TAU), 0.0)
		aceleracao += pulso * 3.4
	velocidade = clampf(velocidade + aceleracao * dt, 0.0, 34.0)
	s += velocidade * dt
	distancia_total += velocidade * dt
	var autoridade:= lerpf(3.2, 8.5, clampf(velocidade / 26.0, 0.0, 1.0)) * (1.0 + slide_amt * 0.55)
	var vel_lat_alvo:= direcao * autoridade - curvatura_em(s) * velocidade * velocidade * 0.55
	lateral_vel = lerpf(lateral_vel, vel_lat_alvo, clampf(dt * 6.0, 0.0, 1.0))
	lateral += lateral_vel * dt
	if absf(lateral) > LARGURA - 0.35:
		lateral = signf(lateral) * (LARGURA - 0.35)
		if absf(lateral_vel) > 2.2:
			velocidade *= 0.82
			tremor = 1.0
			Input.vibrate_handheld(70)
		lateral_vel = -lateral_vel * 0.35
	tremor = move_toward(tremor, 0.0, dt * 2.4)
	if MODOS[modo_idx] != "Treino":
		for ob in obstaculos:
			if absf(ob["s"] - s) < 1.1 and absf(ob["lateral"] - lateral) < 0.75 and velocidade > 4.0:
				velocidade *= 0.45
				tremor = 1.4
				pontos = maxi(pontos - 30, 0)
				ob["s"] = -9999.0
				Input.vibrate_handheld(140)
				hud_centro.text = "Cone!"
				get_tree().create_timer(0.9).timeout.connect(func () -> void:
					if estado == "descendo": hud_centro.text = "")
				break
	var comp: float = serra()["comprimento"]
	match MODOS[modo_idx]:
		"Contra o tempo":
			relogio -= dt
			var marco:= comp * float(checkpoint + 1) / 4.0
			if checkpoint < 3 and s >= marco:
				checkpoint += 1
				relogio += 10.0
				pontos += 100
				hud_centro.text = "+10s"
				get_tree().create_timer(1.0).timeout.connect(func () -> void:
					if estado == "descendo": hud_centro.text = "")
			if relogio <= 0.0:
				terminar(false, "Tempo esgotado!")
		"Duelo":
			var ritmo:= 16.5 + sin(rival_s * 0.004) * 2.2
			ritmo += clampf((s - rival_s) * 0.012, -1.6, 1.6)
			rival_vel = lerpf(rival_vel, ritmo - inclinacao_em(rival_s) * 22.0, dt * 0.8)
			rival_vel = clampf(rival_vel, 6.0, 30.0)
			rival_s += rival_vel * dt
			rival_lateral = sin(rival_s * 0.008) * 2.4
			if rival_s >= comp - 8.0 and s < comp - 8.0:
				terminar(false, "Rival venceu!")
	if s >= comp - 8.0:
		match MODOS[modo_idx]:
			"Estrada infinita":
				volta += 1
				s = 8.0
				velocidade = maxf(velocidade, 13.0)
				hud_centro.text = "Volta %d" % volta
				get_tree().create_timer(1.2).timeout.connect(func () -> void:
					if estado == "descendo": hud_centro.text = "")
			"Treino":
				s = 8.0
				velocidade = maxf(velocidade * 0.6, 8.0)
			_:
				terminar(true, "Chegou!")
	posicionar_rider(dt)
	hud_vel.text = "%d km/h" % int(velocidade * 3.6)
	var extra:= ""
	match MODOS[modo_idx]:
		"Contra o tempo": extra = "Tempo %.0fs" % maxf(relogio, 0.0)
		"Duelo": extra = "1º lugar" if s >= rival_s else "2º lugar"
		"Estrada infinita": extra = "%.1f km" % (distancia_total / 1000.0)
		_: extra = formatar_tempo(tempo)
	var relevo:= "↘ declive" if inclinacao < -0.02 else ("↗ aclive" if inclinacao > 0.02 else "→ plano")
	hud_info.text = "%s\n%d m · %s" % [extra, int(s), relevo]
	barra_progresso.value = clampf(s / comp, 0.0, 1.0) * 1000.0
