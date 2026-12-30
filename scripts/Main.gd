extends Node3D
## Junta tudo: céu e luz, serra, skatistas, câmera, som e telas.
## Fluxo: Vetorial ID → guia (1ª vez) → novidades (se houver) → menu → contagem → descida → fim.

enum Estado { MENU, CONTAGEM, DESCENDO, PAUSADO, FIM }

var estado: Estado = Estado.MENU
var serra_idx: int = 0
var modo_idx: int = 0
var pista: Pista
var mundo: Mundo
var corrida: Corrida
var rider: Rider
var rival: Rider
var camera: Camera3D
var sol: DirectionalLight3D
var ambiente: Environment
var ui: Interface
var perfil: Dictionary
var contagem: float = 0.0
var _ultimo_bip: int = 0
var _inclinacao_neutra: float = 0.0
var _inclinacao_calibrada: bool = false
var _foi_para_fundo: bool = false

func _ready() -> void:
	perfil = Qualidade.perfil(str(Save.ajuste("qualidade")))
	Qualidade.aplicar_viewport(get_viewport(), perfil)
	Som.volume = float(Save.ajuste("volume"))
	_montar_ambiente()
	rider = Rider.new(Color(0.93, 0.44, 0.84), Color(0.95, 0.95, 0.97), int(perfil["particulas"]))
	add_child(rider)
	rival = Rider.new(Color(0.15, 0.75, 0.9), Color(0.1, 0.12, 0.2), int(perfil["particulas"]))
	rival.visible = false
	add_child(rival)
	ui = Interface.new()
	add_child(ui)
	ui.pediu_largar.connect(largar)
	ui.pediu_pausa.connect(pausar)
	ui.pediu_continuar.connect(continuar)
	ui.pediu_recomecar.connect(largar)
	ui.pediu_menu.connect(voltar_menu)
	ui.mudou_serra.connect(func(i: int) -> void:
		serra_idx = i
		construir_mundo())
	ui.mudou_modo.connect(func(i: int) -> void:
		modo_idx = i
		construir_mundo())
	ui.mudou_qualidade.connect(_trocar_qualidade)
	construir_mundo()
	_posicionar(0.0)
	_inicio.call_deferred()

## Vetorial ID, guia e novidades antes do menu.
func _inicio() -> void:
	if not VetorialId.logado():
		ui.tela_conta(_inicio)
		return
	if not Save.guia_visto:
		ui.tela_guia(_inicio)
		return
	if Save.primeira_vez:
		Save.primeira_vez = false
		Save.marcar_novidades_vistas()
	var pendentes: Array = Save.novidades_pendentes()
	if not pendentes.is_empty():
		ui.tela_novidades(pendentes, _inicio)
		return
	voltar_menu()

func _montar_ambiente() -> void:
	var ceu_mat := ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color(0.22, 0.45, 0.78)
	ceu_mat.sky_horizon_color = Color(0.85, 0.78, 0.66)
	ceu_mat.ground_bottom_color = Color(0.24, 0.34, 0.22)
	ceu_mat.ground_horizon_color = Color(0.62, 0.68, 0.58)
	ceu_mat.sun_angle_max = 18.0
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ambiente.ambient_light_energy = 0.5
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure = 1.0
	ambiente.fog_enabled = true
	ambiente.fog_density = 0.00035
	ambiente.fog_sky_affect = 0.55
	var we := WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.88, 0.72)
	sol.light_energy = 1.4
	sol.shadow_blur = 1.2
	sol.shadow_bias = 0.08
	sol.shadow_normal_bias = 2.2
	sol.rotation_degrees = Vector3(-42.0, -128.0, 0.0)
	add_child(sol)
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.08
	add_child(camera)
	_aplicar_perfil_luz()

func _aplicar_perfil_luz() -> void:
	sol.shadow_enabled = bool(perfil["sombra"])
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if int(perfil["cascatas"]) <= 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = float(perfil["dist_sombra"])
	ambiente.glow_enabled = bool(perfil["brilho"])
	ambiente.glow_intensity = 0.3
	camera.far = float(perfil["longe"])

func _trocar_qualidade() -> void:
	perfil = Qualidade.perfil(str(Save.ajuste("qualidade")))
	Qualidade.aplicar_viewport(get_viewport(), perfil)
	_aplicar_perfil_luz()
	Mundo.limpar_cache()
	construir_mundo()

func serra() -> Dictionary:
	return Dados.SERRAS[serra_idx]

func modo() -> String:
	return Dados.MODOS[modo_idx]

func construir_mundo() -> void:
	if mundo:
		mundo.queue_free()
	pista = Pista.new(serra())
	mundo = Mundo.new()
	add_child(mundo)
	mundo.construir(pista, modo() != "Treino", modo() == "Contra o tempo", perfil)
	# a neblina acompanha a serra escolhida
	ambiente.fog_light_color = serra()["nevoa"]
	if estado == Estado.MENU:
		_posicionar(0.0)

# ------------------------------------------------------------------ fluxo

func largar() -> void:
	if modo() == "Carreira" and serra_idx >= Save.desbloqueadas:
		return
	get_tree().paused = false
	construir_mundo()
	corrida = Corrida.new(pista, modo(), mundo.obstaculos)
	corrida.aviso.connect(func(t: String) -> void: ui.centro(t, 1.0))
	corrida.batida.connect(_batida)
	corrida.tombo.connect(func(motivo: String) -> void:
		ui.centro("Tombo!\n%s" % motivo, 1.8)
		if bool(Save.ajuste("vibrar")):
			Input.vibrate_handheld(320))
	corrida.levantou.connect(func() -> void: ui.centro("De pé. Vai!", 0.9))
	corrida.terminou.connect(_terminou)
	rival.visible = corrida.tem_rival()
	_inclinacao_calibrada = false
	estado = Estado.CONTAGEM
	contagem = 3.2
	_ultimo_bip = 4
	ui.mostrar_hud(modo(), str(serra()["nome"]))
	Som.rodando = true
	_posicionar(0.0)

func pausar() -> void:
	if estado != Estado.DESCENDO and estado != Estado.CONTAGEM:
		return
	estado = Estado.PAUSADO
	get_tree().paused = true
	Som.rodando = false
	ui.tela_pausa()

func continuar() -> void:
	if estado != Estado.PAUSADO:
		return
	ui.fechar_pausa()
	get_tree().paused = false
	estado = Estado.CONTAGEM if contagem > 0.0 else Estado.DESCENDO
	Som.rodando = true

func voltar_menu() -> void:
	get_tree().paused = false
	estado = Estado.MENU
	corrida = null
	rival.visible = false
	Som.rodando = false
	ui.esconder_hud()
	ui.modo_idx = modo_idx
	ui.serra_idx = serra_idx
	if not VetorialId.logado():
		ui.tela_conta(_inicio)
		return
	ui.tela_menu()
	_posicionar(0.0)

func _terminou(venceu: bool, motivo: String) -> void:
	estado = Estado.FIM
	Som.rodando = false
	ui.esconder_hud()
	var recorde_novo: bool = false
	if venceu and modo() != "Estrada infinita":
		recorde_novo = Save.registrar_tempo(modo_idx, serra_idx, corrida.tempo)
	var medalha: String = ""
	if venceu and modo() == "Carreira":
		Save.liberar_ate(serra_idx)
		medalha = Corrida.medalha(Corrida.tempo_referencia(pista), corrida.tempo)
	ui.tela_fim(motivo, Corrida.formatar_tempo(corrida.tempo), medalha, recorde_novo, venceu, corrida.quedas)

func _batida(forca: float) -> void:
	Som.bater(forca)
	if bool(Save.ajuste("vibrar")):
		Input.vibrate_handheld(int(70 + forca * 70))

# ------------------------------------------------------------------ entrada

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if estado == Estado.DESCENDO or estado == Estado.CONTAGEM:
			pausar()
		elif estado == Estado.PAUSADO:
			continuar()

func _notification(what: int) -> void:
	# o jogo pausa sozinho ao sair do app ou ao perder o foco da janela
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if estado == Estado.DESCENDO or estado == Estado.CONTAGEM:
			pausar()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if estado == Estado.DESCENDO or estado == Estado.CONTAGEM:
			pausar()
		elif estado == Estado.PAUSADO:
			continuar()

func _entrada(dt: float) -> Dictionary:
	var t: Dictionary = ui.toque.estado
	var d: float = ui.toque.direcao(dt)
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		d -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		d += 1.0
	if bool(Save.ajuste("inclinar")):
		var acc: Vector3 = Input.get_accelerometer()
		if acc.length() > 0.5:
			if not _inclinacao_calibrada:
				_inclinacao_neutra = acc.x
				_inclinacao_calibrada = true
			var desvio: float = acc.x - _inclinacao_neutra
			if absf(desvio) > 0.45:
				d += clampf(desvio / 4.5, -1.0, 1.0)
	return {
		"direcao": clampf(d, -1.0, 1.0),
		"freio": t["freio"] or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S),
		"tuck": t["tuck"] or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W),
		"impulso": t["impulso"] or Input.is_key_pressed(KEY_SPACE),
	}

# ------------------------------------------------------------------ quadro a quadro

func _process(dt: float) -> void:
	match estado:
		Estado.MENU:
			var t: float = Time.get_ticks_msec() / 1000.0
			var centro: Vector3 = pista.pos_em(24.0, 0.0, 2.0)
			camera.global_position = centro + Vector3(sin(t * 0.12) * 17.0, 7.5, cos(t * 0.12) * 17.0)
			camera.look_at(centro + Vector3(0, 1.5, 0), Vector3.UP)
			rider.posar(dt, 0.0, 0.0, 0.0, 0.0, false, 0.0)
			sol.global_position = centro + Vector3(60, 90, 40)
		Estado.CONTAGEM:
			contagem -= dt
			var n: int = maxi(int(ceil(contagem)), 0)
			if n != _ultimo_bip and contagem > 0.2:
				_ultimo_bip = n
				Som.bip(false)
			if contagem > 0.2:
				ui.centro(str(maxi(n, 1)))
			else:
				if _ultimo_bip != 0:
					_ultimo_bip = 0
					Som.bip(true)
				ui.centro("VAI!")
			_posicionar(dt)
			if contagem <= 0.0:
				estado = Estado.DESCENDO
				ui.centro("VAI!", 0.6)
		Estado.DESCENDO:
			corrida.passo(dt, _entrada(dt))
			Som.velocidade = corrida.velocidade / Corrida.VEL_MAX
			Som.slide = maxf(corrida.slide_amt, clampf(corrida.escapando * 1.5, 0.0, 1.0)) if not corrida.caido else 0.0
			if corrida.acabou:
				return
			_posicionar(dt)
			var incl: float = pista.inclinacao_em(corrida.s)
			var relevo: String = "↘ declive" if incl < -0.02 else ("↗ aclive" if incl > 0.02 else "→ plano")
			# a próxima curva fechada aparece no painel com a velocidade para fazê-la
			var cv: Dictionary = pista.proxima_curva(corrida.s)
			if not cv.is_empty() and cv["raio"] < 45.0 and cv["inicio"] - corrida.s < 160.0:
				var falta: float = maxf(cv["inicio"] - corrida.s, 0.0)
				relevo = "%s %s %d km/h%s" % ["Grampo" if cv["grampo"] else "Curva", "→" if cv["lado"] > 0.0 else "←", cv["kmh"], (" em %d m" % int(falta)) if falta > 0.0 else ""]
			ui.atualizar_hud(int(corrida.velocidade * 3.6), corrida.texto_extra(), int(corrida.s), relevo, corrida.s / pista.comprimento)

func _posicionar(dt: float) -> void:
	var s: float = corrida.s if corrida else 0.0
	var lateral: float = corrida.lateral if corrida else 0.0
	var vel: float = corrida.velocidade if corrida else 0.0
	var pos: Vector3 = pista.pos_em(s, lateral, 0.02)
	var tg: Vector3 = pista.tangente_em(s)
	rider.global_transform = Transform3D(pista.base_em(s), pos)
	if corrida and corrida.caido:
		rider.tombar(maxf(dt, 0.001), corrida.tempo_caido, corrida.lado_queda)
	elif corrida:
		rider.posar(maxf(dt, 0.001), vel, corrida.direcao, corrida.tuck_amt, corrida.slide_amt, corrida.remando, corrida.direcao)
		if rival.visible:
			rival.global_transform = Transform3D(pista.base_em(corrida.rival_s), pista.pos_em(corrida.rival_s, corrida.rival_lateral, 0.02))
			rival.posar(maxf(dt, 0.001), corrida.rival_vel, sin(corrida.rival_s * 0.01) * 0.4, 0.3, 0.0, false, 0.0)
	var alvo: Vector3 = pos - tg * 8.6 + Vector3.UP * 4.1 + pista.lado_em(s) * lateral * 0.35
	if dt > 0.0:
		camera.global_position = camera.global_position.lerp(alvo, clampf(dt * 5.5, 0.0, 1.0))
	else:
		camera.global_position = alvo
	var olhar: Vector3 = pos + tg * 13.0 + Vector3.UP * 1.1
	if corrida and corrida.tremor > 0.01:
		olhar += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * corrida.tremor * 0.35
	camera.look_at(olhar, Vector3.UP)
	camera.fov = lerpf(camera.fov, 68.0 + clampf(vel / 32.0, 0.0, 1.0) * 15.0, clampf(dt * 3.0, 0.0, 1.0))
	sol.global_position = pos + Vector3(60, 90, 40)
