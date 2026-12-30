extends SceneTree
## Fotos da etapa 2: grampos, placa de velocidade, tombo e vista de cima da serra.
## Uso: godot --path . --resolution 720x1280 -s res://tools/fotos_pista.gd -- <pasta> <serra> [qualidade] [barras]

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else "user://fotos"
	var serra: int = int(args[1]) if args.size() > 1 else 1
	DirAccess.make_dir_recursive_absolute(pasta)
	await process_frame
	var Save: Node = root.get_node("Save")
	Save.caminho = "user://fotos_pista.cfg"
	Save.apagar_tudo()
	Save.conta = {"token": "teste", "email": "toni@exemplo.com", "aparelho": "longboard-teste"}
	Save.guia_visto = true
	Save.primeira_vez = false
	Save.definir("qualidade", args[2] if args.size() > 2 else "normal")
	Save.salvar()
	var com_barras: bool = args.size() > 3 and args[3] == "barras"
	if com_barras:
		var vp0: Vector2 = root.get_visible_rect().size
		var escala: float = vp0.y / float(DisplayServer.window_get_size().y)
		Tema.simular_barras = Rect2(Vector2(0, 32 * escala * 2.0), Vector2(0, 48 * escala * 2.0))
	var jogo: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(jogo)
	await create_timer(0.8).timeout
	if com_barras:
		jogo.ui._ajustar_margens()
		var camada := CanvasLayer.new()
		camada.layer = 100
		root.add_child(camada)
		var b: Rect2 = Tema.simular_barras
		var vp: Vector2 = root.get_visible_rect().size
		for r in [Rect2(0, 0, vp.x, b.position.y), Rect2(0, vp.y - b.size.y, vp.x, b.size.y)]:
			var c := ColorRect.new()
			c.color = Color(0, 0, 0, 0.92)
			c.position = r.position
			c.size = r.size
			camada.add_child(c)
	jogo.serra_idx = serra
	jogo.modo_idx = 3
	var t0: int = Time.get_ticks_msec()
	jogo.largar()
	print("montar serra: %d ms" % (Time.get_ticks_msec() - t0))
	await create_timer(3.6).timeout
	var p: Pista = jogo.pista
	var g: Dictionary = {}
	for c in p.curvas:
		if c["grampo"]:
			g = c
			break
	var c: Corrida = jogo.corrida
	jogo.ui.toque.visible = true
	jogo.ui.dica_teclado.visible = false
	# 1) chegando no grampo: placa e aviso
	c.s = g["inicio"] - 75.0
	c.velocidade = 16.0
	c.tuck_amt = 0.0
	await create_timer(0.9).timeout
	await _foto(pasta, "1-chegando-no-grampo")
	# 2) dentro do grampo
	c.s = g["inicio"] + (g["fim"] - g["inicio"]) * 0.4
	c.velocidade = 10.0
	c.lateral = 0.5
	await create_timer(0.9).timeout
	await _foto(pasta, "2-no-grampo")
	# 3) tombo na grade
	c.s = g["inicio"] + 6.0
	c.velocidade = 18.0
	c.lateral = Corrida.POS_GRADE - 0.4
	c.lateral_vel = 6.0
	await create_timer(0.7).timeout
	await _foto(pasta, "3-tombo")
	# 4) vista de cima da zona de grampos
	jogo.estado = 0
	jogo.ui.esconder_hud()
	jogo.ui._fechar_tela()
	var cam: Camera3D = jogo.camera
	var meio: Vector3 = p.centro_em(g["inicio"] + 60.0)
	jogo.set_process(false)
	cam.global_position = meio + Vector3(-110, 120, 140)
	cam.look_at(meio + Vector3(0, -15, -40), Vector3.UP)
	cam.far = 1500.0
	await create_timer(0.5).timeout
	await _foto(pasta, "4-vista-de-cima")
	print("FOTOS_OK")
	quit()

func _foto(pasta: String, n: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(pasta + "/" + n + ".png")
