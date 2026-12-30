extends SceneTree
## Mede o tempo para abrir e os quadros por segundo numa descida de 8 s.
## Uso: godot --path . -s res://tools/desempenho.gd -- <leve|normal|alta>

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var perfil: String = args[0] if args.size() > 0 else "leve"
	await process_frame
	var Save: Node = root.get_node("Save")
	Save.caminho = "user://desempenho.cfg"
	Save.apagar_tudo()
	Save.conta = {"token": "teste", "email": "t@t.com"}
	Save.guia_visto = true
	Save.ajustes["qualidade"] = perfil
	Save.salvar()
	var t0: int = Time.get_ticks_msec()
	var jogo: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(jogo)
	await process_frame
	await process_frame
	var abrir: int = Time.get_ticks_msec() - t0
	jogo.largar()
	jogo.contagem = 0.01
	await create_timer(1.0).timeout
	var quadros: int = 0
	var inicio: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < 8000:
		jogo.corrida.velocidade = maxf(jogo.corrida.velocidade, 20.0)
		await process_frame
		quadros += 1
	var fps: float = quadros / ((Time.get_ticks_msec() - inicio) / 1000.0)
	print("DESEMPENHO perfil=%s abrir_ms=%d fps=%.1f" % [perfil, abrir, fps])
	quit()
