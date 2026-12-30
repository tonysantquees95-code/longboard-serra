class_name Tema
extends RefCounted
## Visual da Vetorial Tech no jogo: cores, caixas arredondadas, botões, escolhas com o selecionado à vista
## e as margens seguras (nada embaixo da barra de notificações nem da de navegação).

const FUNDO: Color = Color("0b1020")
const PAINEL: Color = Color(0.055, 0.08, 0.15, 0.94)
const CARTAO: Color = Color("141c30")
const BORDA: Color = Color("26324f")
const DESTAQUE: Color = Color("ed6fd6")      # rosa do longboard (mesmo do ícone)
const DESTAQUE_ESCURO: Color = Color("3a1d40")
const VERDE: Color = Color("35d07f")
const AMARELO: Color = Color("ffc83d")
const TEXTO: Color = Color("eef2fa")
const APAGADO: Color = Color("9aa6bd")

static func tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 26
	t.set_stylebox("panel", "PanelContainer", caixa(PAINEL, 24, BORDA, 2, 26))
	var normal := caixa(CARTAO, 16, BORDA, 2, 14)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", caixa(CARTAO.lightened(0.06), 16, BORDA.lightened(0.2), 2, 14))
	t.set_stylebox("pressed", "Button", caixa(DESTAQUE_ESCURO, 16, DESTAQUE, 2, 14))
	t.set_stylebox("disabled", "Button", caixa(CARTAO.darkened(0.35), 16, BORDA.darkened(0.3), 2, 14))
	var foco := caixa(Color.TRANSPARENT, 16, DESTAQUE, 3, 14)
	foco.draw_center = false
	t.set_stylebox("focus", "Button", foco)
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", TEXTO)
	t.set_color("font_pressed_color", "Button", TEXTO)
	t.set_color("font_disabled_color", "Button", APAGADO.darkened(0.3))
	t.set_color("font_color", "Label", TEXTO)
	var campo := caixa(Color("0f1628"), 14, BORDA, 2, 16)
	t.set_stylebox("normal", "LineEdit", campo)
	t.set_stylebox("focus", "LineEdit", caixa(Color("0f1628"), 14, DESTAQUE, 2, 16))
	t.set_stylebox("read_only", "LineEdit", campo)
	t.set_color("font_color", "LineEdit", TEXTO)
	t.set_color("font_placeholder_color", "LineEdit", APAGADO.darkened(0.15))
	t.set_color("caret_color", "LineEdit", DESTAQUE)
	t.set_font_size("font_size", "LineEdit", 28)
	var trilho := caixa(Color("1b2540"), 10, Color.TRANSPARENT, 0, 0)
	var cheio := caixa(DESTAQUE, 10, Color.TRANSPARENT, 0, 0)
	t.set_stylebox("background", "ProgressBar", trilho)
	t.set_stylebox("fill", "ProgressBar", cheio)
	t.set_stylebox("slider", "HSlider", caixa(Color("1b2540"), 8, Color.TRANSPARENT, 0, 4))
	t.set_stylebox("grabber_area", "HSlider", caixa(DESTAQUE, 8, Color.TRANSPARENT, 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", caixa(DESTAQUE.lightened(0.1), 8, Color.TRANSPARENT, 0, 4))
	t.set_icon("grabber", "HSlider", _bolinha(34, TEXTO))
	t.set_icon("grabber_highlight", "HSlider", _bolinha(34, Color.WHITE))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	t.set_stylebox("scroll", "VScrollBar", caixa(Color(1, 1, 1, 0.06), 4, Color.TRANSPARENT, 0, 3))
	for est in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(est, "VScrollBar", caixa(Color(1, 1, 1, 0.28 if est == "grabber" else 0.45), 4, Color.TRANSPARENT, 0, 3))
	return t

static func caixa(cor: Color, raio: int, borda: Color = Color.TRANSPARENT, largura_borda: int = 0, margem: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.border_color = borda
	s.set_border_width_all(largura_borda)
	s.set_content_margin_all(margem)
	s.anti_aliasing = true
	return s

static func _bolinha(tam: int, cor: Color) -> ImageTexture:
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var r: float = tam / 2.0
	for y in tam:
		for x in tam:
			var d: float = Vector2(x + 0.5 - r, y + 0.5 - r).length()
			img.set_pixel(x, y, Color(cor, clampf(r - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

static func rotulo(texto: String, tamanho: int = 26, cor: Color = TEXTO, centro: bool = false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func botao(texto: String, acao: Callable, principal: bool = false, altura: int = 72) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, altura)
	b.add_theme_font_size_override("font_size", 30 if principal else 26)
	if principal:
		b.add_theme_stylebox_override("normal", caixa(DESTAQUE, 18, DESTAQUE.lightened(0.2), 2, 14))
		b.add_theme_stylebox_override("hover", caixa(DESTAQUE.lightened(0.08), 18, Color.WHITE, 2, 14))
		b.add_theme_stylebox_override("pressed", caixa(DESTAQUE.darkened(0.2), 18, Color.WHITE, 2, 14))
		b.add_theme_color_override("font_color", Color("1a0b1d"))
		b.add_theme_color_override("font_hover_color", Color("1a0b1d"))
		b.add_theme_color_override("font_pressed_color", Color("1a0b1d"))
	b.pressed.connect(acao)
	return b

static func vbox(espaco: int = 16) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", espaco)
	return b

static func hbox(espaco: int = 12) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", espaco)
	return b

## Escolha com o selecionado bem marcado (borda rosa, fundo e ✓) e espaço entre as opções.
## opcoes: Array de [id, titulo, subtitulo(opcional), bloqueado(opcional)]. Devolve o grid; ao_escolher(id).
static func escolhas(opcoes: Array, selecionado: Variant, ao_escolher: Callable, colunas: int = 2) -> GridContainer:
	var g := GridContainer.new()
	g.columns = colunas
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	var botoes: Array = []
	for o in opcoes:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 76 if o.size() < 3 or str(o[2]) == "" else 96)
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 25)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var bloqueado: bool = o.size() > 3 and bool(o[3])
		b.text = str(o[1]) + ("\n" + str(o[2]) if o.size() > 2 and str(o[2]) != "" else "")
		if bloqueado:
			b.modulate = Color(1, 1, 1, 0.55)
		b.set_meta("id", o[0])
		g.add_child(b)
		botoes.append(b)
	var pintar := func(id_atual: Variant) -> void:
		for b in botoes:
			var sel: bool = b.get_meta("id") == id_atual
			b.set_pressed_no_signal(sel)
			var est := caixa(DESTAQUE_ESCURO if sel else CARTAO, 16, DESTAQUE if sel else BORDA, 3 if sel else 2, 14)
			b.add_theme_stylebox_override("normal", est)
			b.add_theme_stylebox_override("pressed", est)
			b.add_theme_stylebox_override("hover", caixa((DESTAQUE_ESCURO if sel else CARTAO).lightened(0.05), 16, DESTAQUE if sel else BORDA.lightened(0.25), 3 if sel else 2, 14))
			b.add_theme_color_override("font_color", TEXTO if sel else Color("c9d1e3"))
			b.add_theme_color_override("font_pressed_color", TEXTO)
			b.icon = _marca(sel)
	for b in botoes:
		b.pressed.connect(func() -> void:
			pintar.call(b.get_meta("id"))
			ao_escolher.call(b.get_meta("id")))
	pintar.call(selecionado)
	return g

static var _marca_sim: ImageTexture
static var _marca_nao: ImageTexture

## Círculo com ✓ para a opção escolhida; anel vazio para as outras.
static func _marca(sel: bool) -> ImageTexture:
	if sel and _marca_sim:
		return _marca_sim
	if not sel and _marca_nao:
		return _marca_nao
	var tam: int = 30
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var r: float = tam / 2.0
	for y in tam:
		for x in tam:
			var p := Vector2(x + 0.5 - r, y + 0.5 - r)
			var d: float = p.length()
			var a: float = 0.0
			var cor: Color = DESTAQUE
			if sel:
				a = clampf(r - d, 0.0, 1.0)
				# ✓ escuro dentro
				var v1 := _dist_seg(p, Vector2(-7, 0), Vector2(-2, 6))
				var v2 := _dist_seg(p, Vector2(-2, 6), Vector2(8, -6))
				if minf(v1, v2) < 2.2:
					cor = Color("1a0b1d")
			else:
				a = clampf(1.0 - absf(d - (r - 2.5)) + 0.6, 0.0, 1.0)
				cor = Color("5a6787")
			img.set_pixel(x, y, Color(cor, a))
	var tex := ImageTexture.create_from_image(img)
	if sel:
		_marca_sim = tex
	else:
		_marca_nao = tex
	return tex

static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (p - (a + ab * t)).length()

## Só para as fotos de teste: finge as barras do Android (em pixels da interface).
static var simular_barras: Rect2 = Rect2()

## position = (esquerda, topo); size = (direita, base), em coordenadas da interface.
static func margens_seguras(no: CanvasItem) -> Rect2:
	if simular_barras != Rect2():
		return simular_barras
	if not OS.has_feature("mobile"):
		return Rect2()
	var janela := Vector2(DisplayServer.window_get_size())
	var tela := Vector2(DisplayServer.screen_get_size())
	if janela.x <= 0.0 or janela.y <= 0.0:
		return Rect2()
	# Com as barras fixas o Android já põe o jogo entre elas: não há o que descontar.
	if janela.x < tela.x or janela.y < tela.y:
		return Rect2()
	var seguro := Rect2(DisplayServer.get_display_safe_area())
	var fator: Vector2 = no.get_viewport_rect().size / janela
	return Rect2(seguro.position.max(Vector2.ZERO) * fator, (janela - seguro.end).max(Vector2.ZERO) * fator)
