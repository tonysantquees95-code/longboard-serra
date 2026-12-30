class_name ControlesToque
extends Control
## Botões de toque com vários dedos ao mesmo tempo (virar e TUCK juntos, por exemplo).
## Arrastar o dedo fora dos botões também vira. Os botões ficam acima da barra de navegação.

var estado: Dictionary = {"esq": false, "dir": false, "freio": false, "tuck": false, "impulso": false}
var arrasto: float = 0.0
var sensibilidade: float = 1.0
var _zonas: Dictionary = {}          # chave -> Control
var _dedos: Dictionary = {}          # índice do dedo -> chave ("" = arrastando)
var ativo: bool = true

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func montar(margem_base: float, margem_lados: float) -> void:
	for c in get_children():
		c.queue_free()
	_zonas.clear()
	var lado: float = clampf(get_viewport_rect().size.x * 0.17, 96.0, 140.0)
	var esq := Tema.hbox(16)
	add_child(esq)
	_ancorar(esq, true, Vector2(lado * 2 + 16, lado), margem_base, margem_lados)
	_zona("esq", "◀", esq, lado)
	_zona("dir", "▶", esq, lado)
	var dir := Tema.vbox(14)
	add_child(dir)
	var linha := Tema.hbox(14)
	dir.add_child(linha)
	_zona("tuck", "TUCK", linha, lado)
	_zona("freio", "FREIO", linha, lado)
	var remar := _zona("impulso", "REMAR", dir, lado)
	remar.custom_minimum_size = Vector2(lado * 2 + 14, lado * 0.62)
	_ancorar(dir, false, Vector2(lado * 2 + 14, lado + 14 + lado * 0.62), margem_base, margem_lados)

## Prende o grupo no canto de baixo, acima da barra de navegação.
func _ancorar(c: Control, esquerda: bool, tam: Vector2, margem_base: float, margem_lados: float) -> void:
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.anchor_left = 0.0 if esquerda else 1.0
	c.anchor_right = c.anchor_left
	c.offset_bottom = -margem_base - 20.0
	c.offset_top = c.offset_bottom - tam.y
	if esquerda:
		c.offset_left = margem_lados + 16.0
		c.offset_right = c.offset_left + tam.x
	else:
		c.offset_right = -margem_lados - 16.0
		c.offset_left = c.offset_right - tam.x

func _zona(chave: String, texto: String, pai: Control, lado: float) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(lado, lado)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(0.05, 0.07, 0.14, 0.55), 22, Color(1, 1, 1, 0.22), 2, 6))
	var l := Tema.rotulo(texto, 30 if texto.length() > 2 else 44, Tema.TEXTO, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	pai.add_child(p)
	_zonas[chave] = p
	return p

func _pintar() -> void:
	for chave in _zonas:
		var on: bool = estado[chave]
		_zonas[chave].add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.DESTAQUE, 0.45) if on else Color(0.05, 0.07, 0.14, 0.55), 22, Tema.DESTAQUE if on else Color(1, 1, 1, 0.22), 3 if on else 2, 6))

func zona_em(pos: Vector2) -> String:
	for chave in _zonas:
		var r: Rect2 = (_zonas[chave] as Control).get_global_rect().grow(10)
		if r.has_point(pos):
			return chave
	return ""

func soltar_tudo() -> void:
	_dedos.clear()
	for k in estado:
		estado[k] = false
	arrasto = 0.0
	_pintar()

func _input(event: InputEvent) -> void:
	if not visible or not ativo:
		return
	if event is InputEventScreenTouch:
		_toque(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		var k: String = _dedos.get(event.index, "")
		if k == "":
			arrasto = clampf(arrasto + event.relative.x * 0.012 * sensibilidade, -1.0, 1.0)
		else:
			# dedo escorregou para outro botão
			var nova: String = zona_em(event.position)
			if nova != k and nova != "":
				estado[k] = false
				estado[nova] = true
				_dedos[event.index] = nova
				_pintar()

func _toque(indice: int, pos: Vector2, apertou: bool) -> void:
	if apertou:
		var k: String = zona_em(pos)
		_dedos[indice] = k
		if k != "":
			estado[k] = true
			get_viewport().set_input_as_handled()
	else:
		var k: String = _dedos.get(indice, "")
		_dedos.erase(indice)
		if k != "":
			estado[k] = false
		else:
			arrasto = 0.0
	_pintar()

## -1 a 1, juntando botões e arrasto. O arrasto volta ao centro sozinho.
func direcao(dt: float) -> float:
	var d: float = 0.0
	if estado["esq"]:
		d -= 1.0
	if estado["dir"]:
		d += 1.0
	d += arrasto
	if not _dedos.values().has(""):
		arrasto = move_toward(arrasto, 0.0, dt * 2.2)
	return clampf(d, -1.0, 1.0)
