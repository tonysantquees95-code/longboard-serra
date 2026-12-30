class_name Rider
extends Node3D
## O skatista e o longboard, montados com peças simples, e a pose a cada quadro
## (agachado no tuck, de lado no slide, remando com a perna de trás).

var shape: Node3D
var rodas: Array = []
var quadril: Node3D
var tronco: Node3D
var bracos: Dictionary = {}
var pernas: Dictionary = {}
var particulas: GPUParticles3D
var remada_fase: float = 0.0

func _init(cor_camisa: Color = Color(0.93, 0.44, 0.84), cor_capacete: Color = Color(0.95, 0.95, 0.97), qtd_particulas: int = 28) -> void:
	var pele := _mat(Color(0.76, 0.55, 0.4), 0.65)
	var camisa := _mat(cor_camisa, 0.85)
	var calca := _mat(Color(0.13, 0.14, 0.2), 0.9)
	var capacete_mat := _mat(cor_capacete, 0.22, 0.1)
	var madeira := _mat(Color(0.62, 0.42, 0.22), 0.55)
	var preto := _mat(Color(0.08, 0.08, 0.1), 0.5)
	shape = Node3D.new()
	add_child(shape)
	_caixa(Vector3(0.26, 0.035, 1.02), madeira, Vector3(0, 0.11, 0), shape)
	_caixa(Vector3(0.24, 0.012, 0.98), preto, Vector3(0, 0.135, 0), shape)
	var metal := _mat(Color(0.6, 0.62, 0.65), 0.35, 0.85)
	var uretano := _mat(Color(0.92, 0.9, 0.85), 0.4)
	for zz in [-0.34, 0.34]:
		_caixa(Vector3(0.24, 0.05, 0.08), metal, Vector3(0, 0.075, zz), shape)
		for xx in [-0.13, 0.13]:
			var roda := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 0.038; cil.bottom_radius = 0.038; cil.height = 0.032; cil.radial_segments = 10
			roda.mesh = cil
			roda.material_override = uretano
			roda.rotation_degrees.z = 90.0
			roda.position = Vector3(xx, 0.038, zz)
			shape.add_child(roda)
			rodas.append(roda)
	quadril = Node3D.new()
	quadril.position = Vector3(0, 0.92, 0)
	add_child(quadril)
	_capsula(0.17, 0.42, calca, quadril, Vector3(0, 0.02, 0)).rotation_degrees.x = 8.0
	tronco = Node3D.new()
	tronco.position = Vector3(0, 0.18, 0)
	quadril.add_child(tronco)
	_capsula(0.19, 0.62, camisa, tronco, Vector3(0, 0.3, 0))
	var cabeca := Node3D.new()
	cabeca.position = Vector3(0, 0.72, 0)
	tronco.add_child(cabeca)
	_esfera(0.14, pele, cabeca, Vector3.ZERO)
	var capacete := _esfera(0.165, capacete_mat, cabeca, Vector3(0, 0.045, 0.01))
	capacete.scale = Vector3(1.0, 0.88, 1.05)
	_caixa(Vector3(0.2, 0.07, 0.03), _mat(Color(0.1, 0.12, 0.2), 0.05, 0.9), Vector3(0, 0.02, -0.14), cabeca).rotation_degrees.x = -12.0
	for nome in ["esq", "dir"]:
		var sinal: float = -1.0 if nome == "esq" else 1.0
		var ombro := Node3D.new()
		ombro.position = Vector3(sinal * 0.24, 0.52, 0)
		tronco.add_child(ombro)
		_capsula(0.065, 0.4, camisa, ombro, Vector3(0, -0.17, 0))
		var cotovelo := Node3D.new()
		cotovelo.position = Vector3(0, -0.34, 0)
		ombro.add_child(cotovelo)
		_capsula(0.055, 0.38, pele, cotovelo, Vector3(0, -0.16, 0))
		_capsula(0.06, 0.14, preto, cotovelo, Vector3(0, -0.36, 0))
		bracos[nome] = {"ombro": ombro, "cotovelo": cotovelo}
	for nome in ["frente", "tras"]:
		var z: float = -0.3 if nome == "frente" else 0.3
		var coxa := Node3D.new()
		coxa.position = Vector3(0.02 if nome == "frente" else -0.02, -0.05, z * 0.35)
		quadril.add_child(coxa)
		_capsula(0.085, 0.48, calca, coxa, Vector3(0, -0.2, 0))
		var joelho := Node3D.new()
		joelho.position = Vector3(0, -0.42, 0)
		coxa.add_child(joelho)
		_capsula(0.07, 0.46, calca, joelho, Vector3(0, -0.19, 0))
		_caixa(Vector3(0.11, 0.07, 0.3), preto, Vector3(0, -0.42, -0.04), joelho)
		pernas[nome] = {"coxa": coxa, "joelho": joelho}
	particulas = GPUParticles3D.new()
	particulas.amount = maxi(qtd_particulas, 4)
	particulas.lifetime = 0.55
	particulas.emitting = false
	var processo := ParticleProcessMaterial.new()
	processo.direction = Vector3(0, 1, 1)
	processo.spread = 35.0
	processo.initial_velocity_min = 1.2
	processo.initial_velocity_max = 3.2
	processo.gravity = Vector3(0, 1.6, 0)
	processo.scale_min = 0.12
	processo.scale_max = 0.3
	processo.color = Color(0.92, 0.92, 0.92, 0.55)
	particulas.process_material = processo
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.32)
	var mat_part := _mat(Color(1, 1, 1, 0.5), 1.0)
	mat_part.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_part.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat_part.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = mat_part
	particulas.draw_pass_1 = quad
	particulas.position = Vector3(0, 0.1, 0.35)
	add_child(particulas)

## tuck e slide de 0 a 1; inclinacao de -1 a 1 (para onde vira); remando: perna de trás empurra o chão.
## Tombo: o corpo vai ao chão para o lado da queda e o skate sai rodando para longe.
func tombar(dt: float, tempo_caido: float, lado: float) -> void:
	var f: float = clampf(dt * 9.0, 0.0, 1.0)
	quadril.rotation.z = lerpf(quadril.rotation.z, lado * 1.45, f)
	quadril.position.y = lerpf(quadril.position.y, 0.28, f)
	tronco.rotation.x = lerpf(tronco.rotation.x, 0.15, f)
	tronco.rotation.y = lerpf(tronco.rotation.y, -0.2, f)
	shape.position.x = lerpf(shape.position.x, lado * minf(tempo_caido * 2.5, 1.8), f)
	if tempo_caido < 0.8:
		shape.rotation.z += lado * dt * 9.0
	else:
		shape.rotation.z = lerpf(shape.rotation.z, lado * PI, f)
	particulas.emitting = false

func posar(dt: float, vel: float, inclinacao: float, tuck: float, slide: float, remando: bool, direcao: float) -> void:
	shape.position.x = lerpf(shape.position.x, 0.0, clampf(dt * 10.0, 0.0, 1.0))
	shape.rotation.z = wrapf(shape.rotation.z, -PI, PI)
	if remando:
		remada_fase += dt * 1.55
	quadril.position.y = lerpf(quadril.position.y, 0.92 - tuck * 0.34 - slide * 0.2, dt * 8.0)
	quadril.rotation.z = lerpf(quadril.rotation.z, -inclinacao * 0.38, dt * 7.0)
	tronco.rotation.x = lerpf(tronco.rotation.x, 0.22 + tuck * 0.75 + slide * 0.3, dt * 7.0)
	tronco.rotation.y = lerpf(tronco.rotation.y, -0.5 - slide * 0.7 + (sin(remada_fase * TAU) * 0.18 if remando else 0.0), dt * 8.0)
	shape.rotation.z = lerpf(shape.rotation.z, -inclinacao * 0.45, dt * 8.0)
	shape.rotation.y = lerpf(shape.rotation.y, slide * 0.85 * signf(direcao if absf(direcao) > 0.05 else 1.0), dt * 8.0)
	for roda in rodas:
		roda.rotate_object_local(Vector3.UP, -vel * dt / 0.038)
	var frente: Dictionary = pernas["frente"]
	var tras: Dictionary = pernas["tras"]
	frente["coxa"].rotation.x = lerpf(frente["coxa"].rotation.x, -0.55 - tuck * 0.7, dt * 8.0)
	frente["joelho"].rotation.x = lerpf(frente["joelho"].rotation.x, 0.85 + tuck * 0.9, dt * 8.0)
	if remando:
		var ciclo: float = sin(remada_fase * TAU)
		tras["coxa"].rotation.x = 0.35 + ciclo * 0.75
		tras["joelho"].rotation.x = 0.5 + maxf(-ciclo, 0.0) * 0.9
	else:
		tras["coxa"].rotation.x = lerpf(tras["coxa"].rotation.x, 0.42 + tuck * 0.55, dt * 8.0)
		tras["joelho"].rotation.x = lerpf(tras["joelho"].rotation.x, 0.8 + tuck * 0.95, dt * 8.0)
	for nome in ["esq", "dir"]:
		var sinal: float = -1.0 if nome == "esq" else 1.0
		var braco: Dictionary = bracos[nome]
		var alvo_z: float = sinal * (0.55 + absf(inclinacao) * 0.5) * (1.0 - tuck * 0.75)
		var alvo_x: float = tuck * 1.15 + (slide * 0.9 if nome == "dir" else -slide * 0.4)
		braco["ombro"].rotation.z = lerpf(braco["ombro"].rotation.z, alvo_z, dt * 7.0)
		braco["ombro"].rotation.x = lerpf(braco["ombro"].rotation.x, alvo_x, dt * 7.0)
		braco["cotovelo"].rotation.x = lerpf(braco["cotovelo"].rotation.x, -0.35 - tuck * 0.5, dt * 7.0)
	particulas.emitting = slide > 0.35 and vel > 8.0

func _mat(cor: Color, rug: float, met: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rug
	m.metallic = met
	return m

func _caixa(tam: Vector3, mat: Material, pos: Vector3, pai: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tam
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi

func _capsula(raio: float, altura: float, mat: Material, pai: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = raio
	mesh.height = altura
	mesh.radial_segments = 10
	mesh.rings = 4
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi

func _esfera(raio: float, mat: Material, pai: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = raio; e.height = raio * 2.0; e.radial_segments = 12; e.rings = 6
	mi.mesh = e
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi
