extends SceneTree
## Testes sem tela: godot --headless --path . -s res://tests/run_tests.gd
## Termina com "N verificações, 0 falhas" quando tudo passa. Usa um save separado.

var total: int = 0
var falhas: int = 0
var Save: Node
var Updater: Node
var VetorialId: Node

func _init() -> void:
	await process_frame
	Save = root.get_node("Save")
	Updater = root.get_node("Updater")
	VetorialId = root.get_node("VetorialId")
	Save.caminho = "user://teste_longboard.cfg"
	Save.apagar_tudo()
	_pista()
	_descidas()
	_regras()
	_save()
	_atualizacao()
	_conta()
	_tela()
	Save.apagar_tudo()
	print("%d verificações, %d falhas" % [total, falhas])
	quit(1 if falhas > 0 else 0)

func ok(condicao: bool, nome: String) -> void:
	total += 1
	if not condicao:
		falhas += 1
		print("FALHOU: ", nome)

func _pista() -> void:
	for cfg in Dados.SERRAS:
		var p := Pista.new(cfg)
		var inicio: Vector3 = p.centro_em(0.0)
		var fim: Vector3 = p.centro_em(p.comprimento)
		ok(fim.y < inicio.y - 100.0, "%s desce" % cfg["nome"])
		var salto: float = 0.0
		var d: float = 0.0
		while d < p.comprimento:
			salto = maxf(salto, (p.centro_em(d + 1.0) - p.centro_em(d)).length())
			d += 25.0
		ok(salto < 1.5, "%s sem degrau na estrada" % cfg["nome"])
		ok(absf(p.lado_em(500.0).length() - 1.0) < 0.001, "%s lado unitário" % cfg["nome"])

## Piloto automático simples: tuck nas retas, mira o centro. Toda serra tem de dar para terminar.
func _piloto(c: Corrida) -> Dictionary:
	var curva: float = c.pista.curvatura_em(c.s + 20.0)
	var alvo: float = clampf(curva * 400.0, -2.5, 2.5)
	var d: float = clampf((alvo - c.lateral) * 0.6 - c.lateral_vel * 0.15, -1.0, 1.0)
	return {"direcao": d, "tuck": absf(curva) < 0.006, "freio": false, "impulso": true}

func _descidas() -> void:
	for i in Dados.SERRAS.size():
		var p := Pista.new(Dados.SERRAS[i])
		var c := Corrida.new(p, "Carreira", [])
		var resultado: Array = []
		c.terminou.connect(func(v: bool, m: String) -> void: resultado.append([v, m]))
		var dt: float = 1.0 / 60.0
		var passos: int = 0
		while not c.acabou and passos < 60 * 600:
			c.passo(dt, _piloto(c))
			passos += 1
		ok(resultado.size() == 1 and resultado[0][0] == true, "%s termina (%.0f s)" % [p.cfg["nome"], c.tempo])
		ok(c.velocidade <= Corrida.VEL_MAX + 0.001, "%s respeita a máxima" % p.cfg["nome"])
		ok(absf(c.lateral) <= Dados.LARGURA, "%s fica na pista" % p.cfg["nome"])
		# contra o tempo: dá para vencer o relógio com uma descida boa
		var ct := Corrida.new(p, "Contra o tempo", [])
		var r2: Array = []
		ct.terminou.connect(func(v: bool, m: String) -> void: r2.append([v, m]))
		passos = 0
		while not ct.acabou and passos < 60 * 600:
			ct.passo(dt, _piloto(ct))
			passos += 1
		ok(r2.size() == 1 and r2[0][0] == true, "%s contra o tempo é vencível" % p.cfg["nome"])

func _regras() -> void:
	ok(Corrida.medalha(3800.0, 150.0) == "Ouro", "medalha de ouro")
	ok(Corrida.medalha(3800.0, 230.0) == "Prata", "medalha de prata")
	ok(Corrida.medalha(3800.0, 400.0) == "Bronze", "medalha de bronze")
	ok(Corrida.formatar_tempo(75.5) == "1:15.50", "formato do tempo")
	var p := Pista.new(Dados.SERRAS[0])
	var c := Corrida.new(p, "Carreira", [{"s": 30.0, "lateral": 0.0}])
	var batidas: Array = []
	c.batida.connect(func(f: float) -> void: batidas.append(f))
	c.s = 28.0
	c.velocidade = 10.0
	c.passo(0.1, {"direcao": 0.0})
	ok(batidas.size() == 1 and c.velocidade < 6.0, "cone freia e avisa")
	c.lateral = Dados.LARGURA
	c.lateral_vel = 5.0
	c.passo(0.016, {"direcao": 1.0})
	ok(absf(c.lateral) <= Dados.LARGURA - 0.35 + 0.001, "grade segura na pista")
	var t := Corrida.new(p, "Treino", [])
	t.s = p.comprimento - 5.0
	t.velocidade = 20.0
	t.passo(0.016, {})
	ok(not t.acabou and t.s < 20.0, "treino recomeça no fim")

func _save() -> void:
	Save.apagar_tudo()
	Save.carregar()
	ok(Save.primeira_vez, "primeira vez sem arquivo")
	ok(Save.novidades_pendentes().size() == Dados.NOVIDADES.size(), "novidades pendentes antes de marcar")
	Save.marcar_novidades_vistas()
	ok(Save.novidades_pendentes().is_empty(), "novidades vistas somem")
	ok(Save.registrar_tempo(2, 1, 120.0), "primeiro tempo é recorde")
	ok(not Save.registrar_tempo(2, 1, 130.0), "tempo pior não é recorde")
	ok(Save.registrar_tempo(2, 1, 110.0), "tempo melhor é recorde")
	Save.liberar_ate(0)
	Save.definir("volume", 0.3)
	Save.carregar()
	ok(not Save.primeira_vez, "arquivo lido")
	ok(is_equal_approx(float(Save.recordes["2_1"]), 110.0), "recorde salvo")
	ok(Save.desbloqueadas == 2, "carreira liberou a 2ª serra")
	ok(is_equal_approx(float(Save.ajuste("volume")), 0.3), "ajuste salvo")
	Save.liberar_ate(99)
	ok(Save.desbloqueadas == Dados.SERRAS.size(), "carreira não passa do total")
	# arquivo estragado: volta a cópia anterior
	Save.salvar()
	var f := FileAccess.open(Save.caminho, FileAccess.WRITE)
	f.store_string("lixo [[[")
	f.close()
	Save.carregar()
	ok(Save.recordes.has("2_1"), "save estragado volta pela cópia")

func _release(tag: String, nome: String, digest: Variant, url: String = "") -> Dictionary:
	var u: String = url if url != "" else "https://github.com/tonysantquees95-code/longboard-serra/releases/download/%s/%s" % [tag, nome]
	var a: Dictionary = {"browser_download_url": u, "size": 1000}
	if digest != null:
		a["digest"] = digest
	return {"tag_name": tag, "assets": [a]}

func _atualizacao() -> void:
	var hash_ok: String = "sha256:" + "a".repeat(64)
	ProjectSettings.set_setting("application/config/build", 0)
	Updater.ler_release(_release("1.9", "LongboardSerra.apk", hash_ok), "LongboardSerra.apk")
	ok(Updater.url == "", "compilação local nunca atualiza")
	ProjectSettings.set_setting("application/config/build", 5)
	Updater.ler_release(_release("1.9", "LongboardSerra.apk", hash_ok), "LongboardSerra.apk")
	ok(Updater.url != "" and Updater.estado == Updater.Estado.DISPONIVEL, "versão nova aceita")
	ok(Updater.impressao == "a".repeat(64), "impressão digital lida")
	Updater.ler_release(_release("1.4", "LongboardSerra.apk", hash_ok), "LongboardSerra.apk")
	ok(Updater.url == "", "versão velha recusada")
	Updater.ler_release(_release("1.9", "LongboardSerra.apk", null), "LongboardSerra.apk")
	ok(Updater.url == "", "sem impressão digital recusada")
	Updater.ler_release(_release("1.9", "LongboardSerra.apk", hash_ok, "https://exemplo.com/1.9/LongboardSerra.apk"), "LongboardSerra.apk")
	ok(Updater.url == "", "endereço de fora recusado")
	Updater.ler_release(_release("1.9", "Outro.apk", hash_ok), "LongboardSerra.apk")
	ok(Updater.url == "", "arquivo de outro nome recusado")
	Updater.ler_release(_release("v0.1.0", "longboard-serra.apk", hash_ok), "LongboardSerra.apk")
	ok(Updater.url == "", "release antiga do teste ignorada")
	Updater.ler_release("lixo", "LongboardSerra.apk")
	ok(Updater.estado == Updater.Estado.PARADO, "resposta estranha não quebra")
	ProjectSettings.set_setting("application/config/build", 0)

func _conta() -> void:
	Save.conta = {}
	VetorialId.ler_resposta(HTTPRequest.RESULT_SUCCESS, 401, '{"error":"E-mail ou senha incorretos."}', "a@b.com")
	ok(not VetorialId.logado() and VetorialId.mensagem == "E-mail ou senha incorretos.", "erro do servidor aparece")
	VetorialId.ler_resposta(HTTPRequest.RESULT_CANT_CONNECT, 0, "", "a@b.com")
	ok(VetorialId.mensagem.begins_with("Sem internet"), "sem internet avisa")
	VetorialId.ler_resposta(HTTPRequest.RESULT_SUCCESS, 200, '{"token":"eyJ.x.y","usuario":{"email":"a@b.com","nome":"Toni"}}', "a@b.com")
	ok(VetorialId.logado() and VetorialId.email() == "a@b.com", "entrada guarda token e e-mail")
	var texto: String = FileAccess.get_file_as_string(Save.caminho)
	ok(not texto.contains("senha"), "senha nunca vai para o arquivo")
	ok(VetorialId.id_do_aparelho().begins_with("longboard-"), "identificador do aparelho")
	Save.conta = {}

func _tela() -> void:
	var escolhido: Array = []
	var g := Tema.escolhas([[0, "A"], [1, "B"]], 1, func(id: Variant) -> void: escolhido.append(id))
	root.add_child(g)
	var b0: Button = g.get_child(0)
	var b1: Button = g.get_child(1)
	ok(b1.button_pressed and not b0.button_pressed, "selecionado aparece marcado")
	b0.emit_signal("pressed")
	ok(escolhido == [0] and b0.button_pressed and not b1.button_pressed, "troca a marca ao escolher")
	g.queue_free()
