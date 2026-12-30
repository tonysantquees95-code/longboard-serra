extends SceneTree
func _init() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	var jogo = cena.instantiate()
	root.add_child(jogo)
	await create_timer(2.5).timeout
	await _salvar("user://prova-menu.png")
	jogo.largar()
	await create_timer(4.0).timeout
	jogo.velocidade = 19.0
	jogo.s = 420.0
	await create_timer(1.2).timeout
	await _salvar("user://prova-descida.png")
	print("TESTE_OK estado=", jogo.estado, " vel_kmh=", int(jogo.velocidade * 3.6), " s=", int(jogo.s))
	quit()
func _salvar(caminho: String) -> void:
	await RenderingServer.frame_post_draw
	var img:= root.get_texture().get_image()
	img.save_png(caminho)
	print("PRINT ", caminho, " ", img.get_size())
