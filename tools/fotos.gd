extends SceneTree
## Tira fotos das telas para conferir o tamanho e as barras do Android.
## Uso: godot --path . --resolution 540x1200 -s res://tools/fotos.gd -- <pasta> <nome> [barras]
## Com "barras", finge a barra de notificações (topo) e a de navegação (base) do Android.

var pasta: String
var nome: String

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	pasta = args[0] if args.size() > 0 else "user://fotos"
	nome = args[1] if args.size() > 1 else "tela"
	DirAccess.make_dir_recursive_absolute(pasta)
	var com_barras: bool = args.size() > 2 and args[2] == "barras"
	await process_frame
	var Save: Node = root.get_node("Save")
	Save.caminho = "user://fotos_save.cfg"
	Save.apagar_tudo()
	Save.conta = {"token": "teste", "email": "toni@exemplo.com", "aparelho": "longboard-teste"}
	Save.guia_visto = false
	Save.salvar()
	await process_frame
	if com_barras:
		var vp: Vector2 = root.get_visible_rect().size
		var escala: float = vp.y / float(DisplayServer.window_get_size().y)
		Tema.simular_barras = Rect2(Vector2(0, 32 * escala * 2.0), Vector2(0, 48 * escala * 2.0))
	var jogo: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(jogo)
	await create_timer(1.5).timeout
	if com_barras:
		jogo.ui._ajustar_margens()
		# barras do Android desenhadas por cima: nada pode ficar escondido embaixo delas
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
	await _foto("1-guia")
	jogo.ui.tela_guia(func() -> void: pass, 1)
	await create_timer(0.3).timeout
	await _foto("2-guia-controles")
	jogo.ui.tela_guia(func() -> void: pass, 2)
	await create_timer(0.3).timeout
	await _foto("2b-guia-curvas")
	Save.conta = {}
	jogo.ui.tela_conta(func() -> void: pass)
	await create_timer(0.3).timeout
	await _foto("3-entrar")
	Save.conta = {"token": "teste", "email": "toni@exemplo.com"}
	jogo.voltar_menu()
	await create_timer(0.6).timeout
	await _foto("4-menu")
	jogo.ui.tela_ajustes("menu")
	await create_timer(0.3).timeout
	await _foto("5-ajustes")
	jogo.ui.tela_novidades(Dados.NOVIDADES, func() -> void: pass)
	await create_timer(0.3).timeout
	await _foto("6-novidades")
	jogo.voltar_menu()
	jogo.largar()
	await create_timer(3.6).timeout
	jogo.corrida.velocidade = 19.0
	jogo.corrida.s = 420.0
	jogo.corrida.tuck_amt = 1.0
	jogo.ui.toque.visible = true
	jogo.ui.dica_teclado.visible = false
	await create_timer(1.0).timeout
	await _foto("7-descida")
	jogo.pausar()
	await create_timer(0.3).timeout
	await _foto("8-pausa")
	jogo.continuar()
	jogo.corrida._fim(true, "Chegou!")
	await create_timer(0.3).timeout
	await _foto("9-fim")
	print("FOTOS_OK ", pasta)
	quit()

func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("%s/%s-%s.png" % [pasta, nome, n])
