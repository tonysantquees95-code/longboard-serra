extends SceneTree
## Gera os PNGs do ícone a partir do icon.svg (o mesmo desenho do Muse).
func _init() -> void:
	var svg: String = FileAccess.get_file_as_string("res://icon.svg")
	for par in [[192, "icone_192.png"], [512, "icone_512.png"], [256, "icone_256.png"], [48, "icone_48.png"]]:
		var img := Image.new()
		img.load_svg_from_string(svg, par[0] / 256.0)
		img.save_png("res://assets/" + par[1])
	# ícone adaptativo do Android: fundo liso e o desenho sem o quadrado, na zona segura (66%)
	var fundo := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	fundo.fill(Color("17122b"))
	fundo.save_png("res://assets/icone_fundo.png")
	var sem_quadro: String = svg.replace('<rect width="256" height="256" rx="48" fill="#17122b"/>', "")
	var desenho := Image.new()
	desenho.load_svg_from_string(sem_quadro, 288.0 / 256.0)
	var frente := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	frente.fill(Color(0, 0, 0, 0))
	frente.blit_rect(desenho, Rect2i(0, 0, 288, 288), Vector2i(72, 72))
	frente.save_png("res://assets/icone_frente.png")
	print("ICONES_OK")
	quit()
