class_name Interface
extends CanvasLayer
## Todas as telas do jogo, no visual da Vetorial Tech e sempre dentro da área segura:
## entrada com o Vetorial ID, guia de boas-vindas, novidades, menu, placar, pausa, fim e ajustes.

signal pediu_largar
signal pediu_pausa
signal pediu_continuar
signal pediu_recomecar
signal pediu_menu
signal mudou_serra(indice: int)
signal mudou_modo(indice: int)
signal mudou_qualidade

var modo_idx: int = 0
var serra_idx: int = 0

var raiz: Control
var area: MarginContainer        # tudo que precisa ficar dentro das barras
var tela: Control                # tela atual (menu, ajustes...)
var hud: Control
var toque: ControlesToque
var hud_vel: Label
var hud_info: Label
var hud_modo: Label
var hud_centro: Label
var barra: ProgressBar
var dica_teclado: Label
var _tela_nome: String = ""
var _voltar_de_ajustes: String = "menu"
var _aviso_id: int = 0
var _margens: Rect2 = Rect2()

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Tema.tema()
	add_child(raiz)
	area = MarginContainer.new()
	area.set_anchors_preset(Control.PRESET_FULL_RECT)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(area)
	_montar_hud()
	toque = ControlesToque.new()
	raiz.add_child(toque)
	toque.visible = false
	get_viewport().size_changed.connect(_ajustar_margens)
	_ajustar_margens.call_deferred()

func _ajustar_margens() -> void:
	# deitado (PC, tablet deitado) usa base de 1280x800; em pé, 720x1280: o texto fica do mesmo tamanho
	var janela: Vector2i = DisplayServer.window_get_size()
	var deitado: bool = janela.x > janela.y
	var base := Vector2i(1280, 800) if deitado else Vector2i(720, 1280)
	if get_tree().root.content_scale_size != base:
		get_tree().root.content_scale_size = base
		_reabrir_tela.call_deferred()
	_margens = Tema.margens_seguras(raiz)
	area.add_theme_constant_override("margin_left", int(_margens.position.x) + 16)
	area.add_theme_constant_override("margin_top", int(_margens.position.y) + 12)
	area.add_theme_constant_override("margin_right", int(_margens.size.x) + 16)
	area.add_theme_constant_override("margin_bottom", int(_margens.size.y) + 12)
	if toque:
		toque.montar(_margens.size.y, maxf(_margens.position.x, _margens.size.x))

## Reabre a tela atual depois de girar, para recalcular larguras.
func _reabrir_tela() -> void:
	match _tela_nome:
		"menu":
			tela_menu()
		"ajustes":
			tela_ajustes(_voltar_de_ajustes)
		"pausa":
			tela_pausa()

func margens() -> Rect2:
	return _margens

# ------------------------------------------------------------------ placar

func _montar_hud() -> void:
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	area.add_child(hud)
	var coluna := Tema.vbox(8)
	coluna.set_anchors_preset(Control.PRESET_TOP_WIDE)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(coluna)
	var topo := Tema.hbox(14)
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(topo)
	hud_vel = Tema.rotulo("0 km/h", 52)
	hud_vel.autowrap_mode = TextServer.AUTOWRAP_OFF
	_sombra(hud_vel)
	topo.add_child(hud_vel)
	hud_info = Tema.rotulo("", 28)
	hud_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sombra(hud_info)
	topo.add_child(hud_info)
	topo.add_child(Icone.botao("pausa", func() -> void: pediu_pausa.emit(), 72))
	barra = ProgressBar.new()
	barra.max_value = 1000.0
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(0, 12)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(barra)
	hud_modo = Tema.rotulo("", 24, Tema.TEXTO, true)
	hud_modo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_sombra(hud_modo)
	coluna.add_child(hud_modo)
	hud_centro = Tema.rotulo("", 78, Tema.TEXTO, true)
	hud_centro.set_anchors_preset(Control.PRESET_CENTER)
	hud_centro.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud_centro.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud_centro.custom_minimum_size = Vector2(560, 0)
	hud_centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_centro.add_theme_constant_override("outline_size", 10)
	hud_centro.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	hud.add_child(hud_centro)
	dica_teclado = Tema.rotulo("← → virar · ↑ tuck · ↓ freio (com ← → faz slide) · espaço remar · Esc pausa", 22, Tema.APAGADO, true)
	dica_teclado.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dica_teclado.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sombra(dica_teclado)
	hud.add_child(dica_teclado)

func _sombra(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)

func mostrar_hud(modo: String, serra: String) -> void:
	_fechar_tela()
	hud.visible = true
	hud_modo.text = "%s · %s" % [modo, serra]
	hud_centro.text = ""
	var com_toque: bool = DisplayServer.is_touchscreen_available()
	toque.visible = com_toque
	toque.soltar_tudo()
	toque.sensibilidade = float(Save.ajuste("sensibilidade"))
	dica_teclado.visible = not com_toque

func esconder_hud() -> void:
	hud.visible = false
	toque.visible = false
	toque.soltar_tudo()

func atualizar_hud(kmh: int, extra: String, metros: int, relevo: String, progresso: float) -> void:
	hud_vel.text = "%d km/h" % kmh
	# aviso de curva fica numa linha só dele, para caber no celular estreito
	if relevo.begins_with("Grampo") or relevo.begins_with("Curva"):
		hud_info.text = "%s · %d m\n%s" % [extra, metros, relevo]
	else:
		hud_info.text = "%s\n%d m · %s" % [extra, metros, relevo]
	barra.value = clampf(progresso, 0.0, 1.0) * 1000.0

## Texto grande no meio da tela. Frases longas (avisos de curva, tombo) usam letra menor para caber.
func centro(texto: String, segundos: float = 0.0) -> void:
	hud_centro.text = texto
	hud_centro.add_theme_font_size_override("font_size", 78 if texto.length() <= 8 else 46)
	if segundos > 0.0:
		_aviso_id += 1
		var meu: int = _aviso_id
		get_tree().create_timer(segundos, false).timeout.connect(func() -> void:
			if meu == _aviso_id:
				hud_centro.text = "")

# ------------------------------------------------------------------ telas

func _fechar_tela() -> void:
	if tela:
		tela.queue_free()
		tela = null
	_tela_nome = ""

## Tela cheia dentro da área segura: painel central de até 680 px com rolagem.
func _tela_cheia(nome: String, largura_max: float = 680.0) -> VBoxContainer:
	_fechar_tela()
	_tela_nome = nome
	var fundo := Control.new()
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	area.add_child(fundo)
	tela = fundo
	var centro_h := HBoxContainer.new()
	centro_h.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro_h.alignment = BoxContainer.ALIGNMENT_CENTER
	fundo.add_child(centro_h)
	var painel := PanelContainer.new()
	painel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel.custom_minimum_size = Vector2(minf(largura_max, raiz.get_viewport_rect().size.x - 32 - _margens.position.x - _margens.size.x), 0)
	centro_h.add_child(painel)
	var coluna := Tema.vbox(12)
	painel.add_child(coluna)
	var rolar := ScrollContainer.new()
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(rolar)
	var conteudo := Tema.vbox(16)
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolar.add_child(_folga(conteudo))
	# rodapé fixo: o botão principal fica sempre à vista, mesmo em tela baixa
	_rodape = Tema.vbox(8)
	coluna.add_child(_rodape)
	return conteudo

var _rodape: VBoxContainer

## Cartão menor no meio da tela (pausa, fim, novidades).
func _cartao(nome: String, largura: float = 560.0, escurecer: bool = true) -> VBoxContainer:
	_fechar_tela()
	_tela_nome = nome
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.45 if escurecer else 0.15)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	area.add_child(fundo)
	tela = fundo
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(c)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(minf(largura, raiz.get_viewport_rect().size.x - 32 - _margens.position.x - _margens.size.x), 0)
	c.add_child(painel)
	var rolar := ScrollContainer.new()
	rolar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	painel.add_child(rolar)
	var v := Tema.vbox(16)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolar.add_child(_folga(v))
	# texto com quebra só sabe a altura depois de ter largura: mede de novo a cada mudança
	v.resized.connect(func() -> void: _caber(rolar, v))
	_caber.call_deferred(rolar, v)
	return v

## Espaço à direita para a barra de rolagem não cobrir o conteúdo.
func _folga(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", 16)
	m.add_child(c)
	return m

## O cartão cresce com o conteúdo até a altura disponível; dali em diante rola.
func _caber(rolar: ScrollContainer, v: Control) -> void:
	if not is_instance_valid(rolar):
		return
	var livre: float = raiz.get_viewport_rect().size.y - _margens.position.y - _margens.size.y - 24 - 52
	rolar.custom_minimum_size.y = minf(v.get_combined_minimum_size().y, livre)

func tela_atual() -> String:
	return _tela_nome

func _cabecalho(v: VBoxContainer, titulo: String, voltar: Callable = Callable()) -> void:
	var h := Tema.hbox(12)
	v.add_child(h)
	if voltar.is_valid():
		h.add_child(Icone.botao("voltar", voltar, 64))
	var t := Tema.rotulo(titulo, 40)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(t)

# ------------------------------------------------------------------ Vetorial ID

func tela_conta(depois: Callable) -> void:
	var v := _cartao("conta", 600, false)
	v.add_child(_espaco(10))
	var marca := Tema.rotulo("Longboard Serra", 52, Tema.TEXTO, true)
	v.add_child(marca)
	v.add_child(Tema.rotulo("Entre com o seu Vetorial ID para jogar. É grátis.", 26, Tema.APAGADO, true))
	v.add_child(_espaco(8))
	v.add_child(Tema.rotulo("E-mail", 24, Tema.APAGADO))
	var email := LineEdit.new()
	email.placeholder_text = "seu@email.com"
	email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	email.custom_minimum_size = Vector2(0, 72)
	email.text = VetorialId.email()
	v.add_child(email)
	v.add_child(Tema.rotulo("Senha", 24, Tema.APAGADO))
	var linha := Tema.hbox(10)
	v.add_child(linha)
	var senha := LineEdit.new()
	senha.secret = true
	senha.placeholder_text = "Sua senha do Vetorial ID"
	senha.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	senha.custom_minimum_size = Vector2(0, 72)
	senha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(senha)
	var ver := Tema.botao("Mostrar", func() -> void: pass, false, 72)
	ver.custom_minimum_size.x = 140
	ver.pressed.connect(func() -> void:
		senha.secret = not senha.secret
		ver.text = "Mostrar" if senha.secret else "Ocultar")
	linha.add_child(ver)
	var msg := Tema.rotulo("", 24, Tema.AMARELO, true)
	var entrar := Tema.botao("Entrar", func() -> void: pass, true, 84)
	var enviar := func() -> void:
		VetorialId.entrar(email.text, senha.text)
	entrar.pressed.connect(enviar)
	senha.text_submitted.connect(func(_t: String) -> void: enviar.call())
	email.text_submitted.connect(func(_t: String) -> void: senha.grab_focus())
	v.add_child(entrar)
	v.add_child(msg)
	var ao_mudar := func() -> void:
		if not is_instance_valid(msg):
			return
		msg.text = VetorialId.mensagem
		entrar.disabled = VetorialId.ocupado
		if VetorialId.logado():
			senha.text = ""
			depois.call()
	VetorialId.mudou.connect(ao_mudar)
	v.tree_exiting.connect(func() -> void:
		if VetorialId.mudou.is_connected(ao_mudar):
			VetorialId.mudou.disconnect(ao_mudar))
	var links := Tema.hbox(12)
	v.add_child(links)
	for par in [["Criar conta", VetorialId.abrir_criar_conta], ["Esqueci a senha", VetorialId.abrir_esqueci]]:
		var b := Tema.botao(par[0], par[1], false, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		links.add_child(b)
	v.add_child(Tema.rotulo("Depois de entrar uma vez, o jogo abre sem internet. A senha não fica guardada no aparelho.", 22, Tema.APAGADO, true))

# ------------------------------------------------------------------ guia de boas-vindas

const GUIA: Array = [
	["Bem-vindo à serra", "Desça as estradas de serra mais bonitas do Brasil num longboard: Graciosa, Rio do Rastro, Corvo Branco, Serra do Mar e Estrada Real."],
	["Como controlar", "No celular: ◀ ▶ ou arraste o dedo para virar. TUCK agacha e ganha velocidade. FREIO junto com ◀ ou ▶ faz o slide. REMAR dá impulso no plano.\n\nNo computador: setas para virar, ↑ tuck, ↓ freio, espaço remar, Esc pausa."],
	["Curvas e tombos", "Antes de cada curva fechada, uma placa mostra a velocidade. Chegou rápido demais, as rodas escapam: freie antes ou faça o slide.\n\nBater forte na grade ou sair da pista onde não há grade dá tombo. Você levanta um pouco antes e continua."],
	["Modos de jogo", "Contra o tempo, Duelo com rival, Carreira com medalhas, Treino sem cones e Estrada infinita. Seus recordes ficam salvos."],
	["Permissões", "O jogo vibra nas batidas (pode desligar em Ajustes). Para se atualizar sozinho, o Android pede para permitir instalar apps pelo Longboard Serra. Você pode permitir agora ou na hora da primeira atualização."],
]

func tela_guia(depois: Callable, pagina: int = 0) -> void:
	var v := _cartao("guia", 620, false)
	var passos := Tema.rotulo("%d de %d" % [pagina + 1, GUIA.size()], 22, Tema.APAGADO, true)
	v.add_child(passos)
	var pontos := Tema.hbox(10)
	pontos.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in GUIA.size():
		var p := Panel.new()
		p.custom_minimum_size = Vector2(36 if i == pagina else 14, 14)
		p.add_theme_stylebox_override("panel", Tema.caixa(Tema.DESTAQUE if i == pagina else Tema.BORDA, 7))
		pontos.add_child(p)
	v.add_child(pontos)
	v.add_child(_espaco(12))
	v.add_child(Tema.rotulo(GUIA[pagina][0], 44, Tema.TEXTO, true))
	v.add_child(Tema.rotulo(GUIA[pagina][1], 27, Color("c9d1e3"), true))
	v.add_child(_espaco(12))
	var ultima: bool = pagina == GUIA.size() - 1
	if ultima and OS.has_feature("android"):
		v.add_child(Tema.botao("Permitir instalar atualizações", func() -> void:
			if Engine.has_singleton(Updater.INSTALADOR):
				Engine.get_singleton(Updater.INSTALADOR).call("permissao"), false, 72))
	var h := Tema.hbox(12)
	v.add_child(h)
	if pagina > 0:
		var b := Tema.botao("Voltar", func() -> void: tela_guia(depois, pagina - 1), false, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	var seguir := Tema.botao("Começar a descer" if ultima else "Próximo", func() -> void:
		if ultima:
			Save.guia_visto = true
			Save.salvar()
			depois.call()
		else:
			tela_guia(depois, pagina + 1), true, 76)
	seguir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(seguir)
	if not ultima:
		v.add_child(Tema.botao("Pular o guia", func() -> void:
			Save.guia_visto = true
			Save.salvar()
			depois.call(), false, 60))

# ------------------------------------------------------------------ novidades

func tela_novidades(lista: Array, depois: Callable) -> void:
	var v := _cartao("novidades", 600)
	v.add_child(Tema.rotulo("O que há de novo", 40, Tema.TEXTO, true))
	v.add_child(Tema.rotulo("Versão " + Updater.versao_instalada(), 22, Tema.APAGADO, true))
	for n in lista:
		v.add_child(Tema.rotulo(str(n["titulo"]), 30, Tema.DESTAQUE))
		for item in n["itens"]:
			v.add_child(Tema.rotulo("•  " + str(item), 25, Color("c9d1e3")))
	v.add_child(Tema.botao("Entendi", func() -> void:
		Save.marcar_novidades_vistas()
		depois.call(), true, 76))

# ------------------------------------------------------------------ menu

func tela_menu() -> void:
	var v := _tela_cheia("menu")
	var topo := Tema.hbox(12)
	v.add_child(topo)
	var titulos := Tema.vbox(2)
	titulos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulos.add_child(Tema.rotulo("Longboard Serra", 46))
	titulos.add_child(Tema.rotulo("Vetorial Tech · serras brasileiras", 22, Tema.APAGADO))
	topo.add_child(titulos)
	topo.add_child(Icone.botao("engrenagem", func() -> void: tela_ajustes("menu"), 72))
	v.add_child(_secao("Modo de jogo"))
	var opcoes_modo: Array = []
	for i in Dados.MODOS.size():
		opcoes_modo.append([i, Dados.MODOS[i], ""])
	var desc := Tema.rotulo(Dados.DESCRICAO_MODOS[Dados.MODOS[modo_idx]], 23, Tema.APAGADO)
	v.add_child(Tema.escolhas(opcoes_modo, modo_idx, func(id: Variant) -> void:
		modo_idx = int(id)
		desc.text = Dados.DESCRICAO_MODOS[Dados.MODOS[modo_idx]]
		mudou_modo.emit(modo_idx)
		_atualizar_serras(), 2))
	v.add_child(desc)
	v.add_child(_secao("Serra"))
	var caixa_serras := Tema.vbox(0)
	caixa_serras.name = "Serras"
	v.add_child(caixa_serras)
	var recorde := Tema.rotulo("", 24, Tema.APAGADO)
	recorde.name = "Recorde"
	v.add_child(recorde)
	var aviso := Tema.rotulo("", 24, Tema.AMARELO, true)
	aviso.name = "Aviso"
	v.add_child(aviso)
	var largar := Tema.botao("Largar", func() -> void: pediu_largar.emit(), true, 96)
	largar.add_theme_font_size_override("font_size", 38)
	_rodape.add_child(largar)
	_menu_caixa = v
	_largar = largar
	_atualizar_serras()

var _menu_caixa: VBoxContainer
var _largar: Button

func _atualizar_serras() -> void:
	if not is_instance_valid(_menu_caixa):
		return
	var caixa: VBoxContainer = _menu_caixa.get_node("Serras")
	for c in caixa.get_children():
		c.queue_free()
	var carreira: bool = Dados.MODOS[modo_idx] == "Carreira"
	var opcoes: Array = []
	for i in Dados.SERRAS.size():
		var s: Dictionary = Dados.SERRAS[i]
		var bloqueada: bool = carreira and i >= Save.desbloqueadas
		var sub: String = "Vença a anterior" if bloqueada else ("%.1f km" % (float(s["comprimento"]) / 1000.0)).replace(".", ",") + " · %d m" % int(s["queda"])
		opcoes.append([i, str(s["nome"]), sub, bloqueada])
	caixa.add_child(Tema.escolhas(opcoes, serra_idx, func(id: Variant) -> void:
		serra_idx = int(id)
		mudou_serra.emit(serra_idx)
		_atualizar_recorde(), 2))
	_atualizar_recorde()

func _atualizar_recorde() -> void:
	if not is_instance_valid(_menu_caixa):
		return
	var l: Label = _menu_caixa.get_node("Recorde")
	var chave: String = Save.chave_recorde(modo_idx, serra_idx)
	var t: String = "Recorde: %s" % Corrida.formatar_tempo(float(Save.recordes[chave])) if Save.recordes.has(chave) else "Sem recorde ainda nesta serra e modo."
	if Dados.MODOS[modo_idx] == "Carreira":
		t += "\nCarreira: %d de %d serras liberadas" % [Save.desbloqueadas, Dados.SERRAS.size()]
	l.text = t
	var largar: Button = _largar
	var bloqueada: bool = Dados.MODOS[modo_idx] == "Carreira" and serra_idx >= Save.desbloqueadas
	largar.disabled = bloqueada
	(_menu_caixa.get_node("Aviso") as Label).text = "Esta serra abre quando você vencer a anterior na Carreira." if bloqueada else ""

func _secao(texto: String) -> Label:
	var l := Tema.rotulo(texto, 28, Tema.TEXTO)
	l.add_theme_constant_override("line_spacing", 0)
	return l

func _espaco(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

# ------------------------------------------------------------------ pausa e fim

func tela_pausa() -> void:
	toque.soltar_tudo()
	var v := _cartao("pausa", 520)
	v.add_child(Tema.rotulo("Pausado", 44, Tema.TEXTO, true))
	v.add_child(Tema.botao("Continuar", func() -> void: pediu_continuar.emit(), true, 84))
	v.add_child(Tema.botao("Recomeçar a descida", func() -> void: pediu_recomecar.emit(), false, 76))
	v.add_child(Tema.botao("Ajustes", func() -> void: tela_ajustes("pausa"), false, 76))
	v.add_child(Tema.botao("Sair para o menu", func() -> void: pediu_menu.emit(), false, 76))

func fechar_pausa() -> void:
	if _tela_nome == "pausa" or _tela_nome == "ajustes":
		_fechar_tela()

func tela_fim(titulo: String, tempo_txt: String, medalha: String, recorde_novo: bool, venceu: bool, quedas: int = 0) -> void:
	toque.soltar_tudo()
	toque.visible = false
	var v := _cartao("fim", 560)
	v.add_child(Tema.rotulo(titulo, 50, Tema.VERDE if venceu else Tema.AMARELO, true))
	v.add_child(Tema.rotulo(tempo_txt, 40, Tema.TEXTO, true))
	if medalha != "":
		var cores: Dictionary = {"Ouro": Color("ffd54a"), "Prata": Color("d7dde8"), "Bronze": Color("d39159")}
		v.add_child(Tema.rotulo("Medalha de " + medalha.to_lower(), 32, cores.get(medalha, Tema.TEXTO), true))
	if recorde_novo:
		v.add_child(Tema.rotulo("Novo recorde!", 30, Tema.DESTAQUE, true))
	if quedas > 0:
		v.add_child(Tema.rotulo("1 tombo na descida" if quedas == 1 else "%d tombos na descida" % quedas, 26, Tema.APAGADO, true))
	v.add_child(Tema.botao("Descer de novo", func() -> void: pediu_recomecar.emit(), true, 84))
	v.add_child(Tema.botao("Menu", func() -> void: pediu_menu.emit(), false, 76))

# ------------------------------------------------------------------ ajustes

func tela_ajustes(voltar_para: String) -> void:
	_voltar_de_ajustes = voltar_para
	var v := _tela_cheia("ajustes")
	_cabecalho(v, "Ajustes", func() -> void:
		if _voltar_de_ajustes == "pausa":
			tela_pausa()
		else:
			tela_menu())
	v.add_child(_secao("Imagem"))
	var q: Array = []
	for k in ["auto", "leve", "normal", "alta"]:
		q.append([k, Qualidade.NOMES[k], {"auto": "Pelo aparelho", "leve": "PC e celular simples", "normal": "Equilíbrio", "alta": "Celular forte"}[k]])
	v.add_child(Tema.escolhas(q, Save.ajuste("qualidade"), func(id: Variant) -> void:
		Save.definir("qualidade", str(id))
		mudou_qualidade.emit(), 2))
	v.add_child(Tema.rotulo("Agora: " + Qualidade.NOMES[Qualidade.resolver(str(Save.ajuste("qualidade")))], 22, Tema.APAGADO))
	v.add_child(_secao("Som"))
	v.add_child(_deslizar(0.0, 1.0, float(Save.ajuste("volume")), func(x: float) -> void:
		Save.definir("volume", x)
		Som.volume = x))
	v.add_child(_secao("Vibrar nas batidas"))
	v.add_child(Tema.escolhas([[true, "Ligado"], [false, "Desligado"]], bool(Save.ajuste("vibrar")), func(id: Variant) -> void: Save.definir("vibrar", bool(id)), 2))
	if DisplayServer.is_touchscreen_available():
		v.add_child(_secao("Inclinar o celular para virar"))
		v.add_child(Tema.escolhas([[true, "Ligado"], [false, "Desligado"]], bool(Save.ajuste("inclinar")), func(id: Variant) -> void: Save.definir("inclinar", bool(id)), 2))
		v.add_child(_secao("Sensibilidade do arrasto"))
		v.add_child(_deslizar(0.6, 1.6, float(Save.ajuste("sensibilidade")), func(x: float) -> void:
			Save.definir("sensibilidade", x)
			toque.sensibilidade = x))
	v.add_child(_secao("Conta"))
	v.add_child(Tema.rotulo(("Conectado como " + VetorialId.email()) if VetorialId.logado() else "Sem conta conectada.", 24, Tema.APAGADO))
	if VetorialId.logado():
		v.add_child(Tema.botao("Sair da conta", func() -> void:
			VetorialId.sair()
			pediu_menu.emit(), false, 68))
	v.add_child(_secao("Aplicativo"))
	_bloco_atualizar(v)
	v.add_child(Tema.botao("O que há de novo", func() -> void: tela_novidades(Dados.NOVIDADES, func() -> void: tela_ajustes(_voltar_de_ajustes)), false, 68))
	v.add_child(Tema.botao("Rever o guia de boas-vindas", func() -> void: tela_guia(func() -> void: tela_ajustes(_voltar_de_ajustes)), false, 68))
	v.add_child(Tema.botao("Enviar feedback / Reportar erro", func() -> void:
		OS.shell_open("%s/feedback?app=longboard&v=%s&p=%s" % [Dados.SERVIDOR, Updater.versao_instalada().uri_encode(), VetorialId.plataforma()]), false, 68))
	v.add_child(Tema.rotulo("Longboard Serra · versão %s · Vetorial Tech" % Updater.versao_instalada(), 22, Tema.APAGADO, true))

func _bloco_atualizar(v: VBoxContainer) -> void:
	var botao := Tema.botao("Atualizar", func() -> void: pass, true, 76)
	var barra_dl := ProgressBar.new()
	barra_dl.max_value = 1.0
	barra_dl.show_percentage = false
	barra_dl.custom_minimum_size = Vector2(0, 14)
	var status := Tema.rotulo(Updater.texto, 23, Tema.APAGADO, true)
	v.add_child(botao)
	v.add_child(barra_dl)
	v.add_child(status)
	var pintar := func() -> void:
		if not is_instance_valid(botao):
			return
		status.text = Updater.texto
		barra_dl.visible = Updater.estado == Updater.Estado.BAIXANDO or Updater.estado == Updater.Estado.PRONTO
		barra_dl.value = Updater.progresso
		var e: int = Updater.estado
		if e == Updater.Estado.DISPONIVEL:
			botao.text = "Baixar a versão " + Updater.versao
			botao.disabled = false
		elif e == Updater.Estado.BAIXANDO:
			botao.text = "Baixando..."
			botao.disabled = true
		elif e == Updater.Estado.PRONTO:
			botao.text = "Instalar"
			botao.disabled = false
		elif e == Updater.Estado.PROCURANDO:
			botao.text = "Procurando..."
			botao.disabled = true
		else:
			botao.text = "Atualizar"
			botao.disabled = false
	botao.pressed.connect(func() -> void:
		if Updater.estado == Updater.Estado.DISPONIVEL:
			Updater.baixar()
		elif Updater.estado == Updater.Estado.PRONTO:
			Updater.instalar()
		else:
			Updater.procurar())
	Updater.mudou.connect(pintar)
	botao.tree_exiting.connect(func() -> void:
		if Updater.mudou.is_connected(pintar):
			Updater.mudou.disconnect(pintar))
	pintar.call()

func _deslizar(minimo: float, maximo: float, valor: float, ao_mudar: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = 0.05
	s.value = valor
	s.custom_minimum_size = Vector2(0, 56)
	s.value_changed.connect(ao_mudar)
	return s
