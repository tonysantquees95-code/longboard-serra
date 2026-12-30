extends Node
## Entrada com o Vetorial ID (app "longboard", grátis, sem limite de aparelhos).
## A senha só passa pela memória até o servidor responder; o jogo guarda apenas o token e o e-mail.
## Depois da primeira entrada o jogo abre sem internet.

signal mudou

var ocupado: bool = false
var mensagem: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func logado() -> bool:
	return str(Save.conta.get("token", "")) != ""

func email() -> String:
	return str(Save.conta.get("email", ""))

func nome() -> String:
	var n: String = str(Save.conta.get("nome", ""))
	return n if n != "" else email()

func id_do_aparelho() -> String:
	var atual: String = str(Save.conta.get("aparelho", ""))
	if atual.length() >= 8:
		return atual
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(16)
	atual = "longboard-" + bytes.hex_encode()
	Save.conta["aparelho"] = atual
	Save.salvar()
	return atual

static func plataforma() -> String:
	if OS.has_feature("android"):
		return "android"
	if OS.has_feature("windows"):
		return "windows"
	return "web"

func entrar(email_digitado: String, senha: String) -> void:
	if ocupado:
		return
	var e: String = email_digitado.strip_edges().to_lower()
	if e.is_empty() or senha.is_empty():
		_dizer("Preencha o e-mail e a senha.")
		return
	var corpo: Dictionary = {
		"email": e, "senha": senha, "app": Dados.APP_ID, "origem": "app",
		"dispositivo": {"id": id_do_aparelho(), "nome": _nome_do_aparelho(), "plataforma": plataforma()},
	}
	ocupado = true
	_dizer("Entrando...")
	var pedido := HTTPRequest.new()
	pedido.timeout = 20.0
	add_child(pedido)
	pedido.request_completed.connect(func(resultado: int, codigo: int, _h: PackedStringArray, resposta: PackedByteArray) -> void:
		pedido.queue_free()
		ocupado = false
		ler_resposta(resultado, codigo, resposta.get_string_from_utf8(), e))
	var ok: int = pedido.request(Dados.SERVIDOR + "/id/entrar", ["Content-Type: application/json", "User-Agent: LongboardSerra"], HTTPClient.METHOD_POST, JSON.stringify(corpo))
	corpo.clear()
	if ok != OK:
		pedido.queue_free()
		ocupado = false
		_dizer("Não consegui falar com o servidor agora.")

## Separado para os testes.
func ler_resposta(resultado: int, codigo: int, texto: String, e: String) -> void:
	if resultado != HTTPRequest.RESULT_SUCCESS:
		_dizer("Sem internet. Na primeira entrada é preciso estar conectado.")
		return
	var dados: Variant = JSON.parse_string(texto)
	if codigo == 200 and dados is Dictionary and str(dados.get("token", "")) != "":
		var usuario: Dictionary = dados.get("usuario", {}) if dados.get("usuario") is Dictionary else {}
		Save.conta["token"] = str(dados["token"])
		Save.conta["email"] = str(usuario.get("email", e))
		Save.conta["nome"] = str(usuario.get("nome", ""))
		Save.salvar()
		_dizer("")
		return
	var erro: String = ""
	if dados is Dictionary:
		erro = str(dados.get("error", dados.get("mensagem", "")))
	_dizer(erro if erro != "" else "Não consegui entrar agora. Tente de novo.")

func sair() -> void:
	var token: String = str(Save.conta.get("token", ""))
	var aparelho: String = str(Save.conta.get("aparelho", ""))
	Save.conta = {"aparelho": aparelho}
	Save.salvar()
	_dizer("")
	if token == "":
		return
	var pedido := HTTPRequest.new()
	pedido.timeout = 10.0
	add_child(pedido)
	pedido.request_completed.connect(func(_r: int, _c: int, _h: PackedStringArray, _b: PackedByteArray) -> void: pedido.queue_free())
	if pedido.request(Dados.SERVIDOR + "/id/sair", ["Authorization: Bearer " + token, "Content-Type: application/json"], HTTPClient.METHOD_POST, "{}") != OK:
		pedido.queue_free()

func abrir_criar_conta() -> void:
	OS.shell_open(Dados.SERVIDOR + "/id?app=" + Dados.APP_ID)

func abrir_esqueci() -> void:
	OS.shell_open(Dados.SERVIDOR + "/id?plataforma=" + plataforma())

func _nome_do_aparelho() -> String:
	var m: String = OS.get_model_name()
	if m.is_empty() or m == "GenericDevice":
		m = OS.get_name()
	return m.substr(0, 60)

func _dizer(t: String) -> void:
	mensagem = t
	mudou.emit()
