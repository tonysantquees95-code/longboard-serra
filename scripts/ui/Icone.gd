class_name Icone
extends Control
## Ícones desenhados no traço do jogo (linha arredondada, cor do texto).
## engrenagem: dentes de verdade e furo no meio (nunca parecida com um sol).

var tipo: String = "engrenagem"
var cor: Color = Tema.TEXTO

func _init(t: String = "engrenagem", tamanho: float = 44.0) -> void:
	tipo = t
	custom_minimum_size = Vector2(tamanho, tamanho)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = minf(size.x, size.y) / 2.0
	match tipo:
		"engrenagem":
			_engrenagem(c, r)
		"pausa":
			var w: float = r * 0.32
			var h: float = r * 1.2
			draw_rect(Rect2(c + Vector2(-r * 0.5, -h / 2.0), Vector2(w, h)), cor)
			draw_rect(Rect2(c + Vector2(r * 0.18, -h / 2.0), Vector2(w, h)), cor)
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.4, -r * 0.6), c + Vector2(r * 0.65, 0), c + Vector2(-r * 0.4, r * 0.6)]), cor)
		"voltar":
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.25, -r * 0.6), c + Vector2(-r * 0.35, 0), c + Vector2(r * 0.25, r * 0.6)]), cor, maxf(r * 0.18, 2.0), true)
		"fechar":
			var k: float = r * 0.5
			draw_line(c + Vector2(-k, -k), c + Vector2(k, k), cor, maxf(r * 0.16, 2.0), true)
			draw_line(c + Vector2(k, -k), c + Vector2(-k, k), cor, maxf(r * 0.16, 2.0), true)

func _engrenagem(c: Vector2, r: float) -> void:
	var dentes: int = 8
	var externo: float = r * 0.95
	var interno: float = r * 0.72
	var pts := PackedVector2Array()
	for i in dentes:
		var base: float = TAU * i / dentes
		var meio: float = TAU / dentes
		# cada dente: subida, topo reto, descida, vale
		pts.append(c + Vector2.from_angle(base - meio * 0.30) * interno)
		pts.append(c + Vector2.from_angle(base - meio * 0.18) * externo)
		pts.append(c + Vector2.from_angle(base + meio * 0.18) * externo)
		pts.append(c + Vector2.from_angle(base + meio * 0.30) * interno)
	draw_colored_polygon(pts, cor)
	# furo do meio
	draw_circle(c, r * 0.32, Tema.FUNDO if get_parent() == null else _cor_de_fundo())

func _cor_de_fundo() -> Color:
	var p: Node = get_parent()
	while p:
		if p is Button:
			var s: StyleBox = (p as Button).get_theme_stylebox("normal")
			if s is StyleBoxFlat:
				return (s as StyleBoxFlat).bg_color
		p = p.get_parent()
	return Tema.CARTAO

## Botão quadrado só com ícone (pausa, ajustes, voltar).
static func botao(t: String, acao: Callable, tamanho: int = 76) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(tamanho, tamanho)
	b.tooltip_text = {"engrenagem": "Ajustes", "pausa": "Pausar", "voltar": "Voltar", "fechar": "Fechar", "play": "Continuar"}.get(t, "")
	b.pressed.connect(acao)
	var i := Icone.new(t, 8.0)
	b.add_child(i)
	i.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m: float = tamanho * 0.24
	i.offset_left = m; i.offset_top = m; i.offset_right = -m; i.offset_bottom = -m
	return b
