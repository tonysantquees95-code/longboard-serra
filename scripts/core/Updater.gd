extends Node
## Atualização por dentro, no padrão da suíte: verificar → barra de download → a pessoa toca em Instalar.
## Só aceita arquivos das releases "1.N" deste repositório, com o tamanho e a impressão digital (SHA-256)
## que o GitHub informa. Em compilação local (número 0) a procura funciona, mas nunca "atualiza".

signal mudou

enum Estado { PARADO, PROCURANDO, DISPONIVEL, BAIXANDO, PRONTO }

const ULTIMA: String = "https://api.github.com/repos/tonysantquees95-code/longboard-serra/releases/latest"
const PREFIXO: String = "https://github.com/tonysantquees95-code/longboard-serra/releases/download/"
const PASTA: String = "user://atualizacao"
const INSTALADOR: String = "LongboardInstalador"

var estado: Estado = Estado.PARADO
var texto: String = ""
var url: String = ""
var versao: String = ""
var tamanho: int = 0
var impressao: String = ""
var progresso: float = 0.0
var arquivo_local: String = ""

var _download: HTTPRequest

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func compilacao_instalada() -> int:
	return int(ProjectSettings.get_setting("application/config/build", 0))

func versao_instalada() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0"))

## Nome do arquivo da release para este sistema.
static func arquivo_da_plataforma() -> String:
	if OS.has_feature("android"):
		return "LongboardSerra.apk"
	if OS.has_feature("windows"):
		return "LongboardSerra-Setup.exe"
	return "longboard-serra.deb"

func procurar() -> void:
	if estado == Estado.PROCURANDO or estado == Estado.BAIXANDO:
		return
	estado = Estado.PROCURANDO
	url = ""
	_dizer("Procurando atualização...")
	var pedido := HTTPRequest.new()
	pedido.timeout = 15.0
	pedido.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pedido)
	pedido.request_completed.connect(func(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
		pedido.queue_free()
		if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
			_falhar("Não consegui procurar agora. Confira a internet.")
		else:
			ler_release(JSON.parse_string(corpo.get_string_from_utf8()), arquivo_da_plataforma()))
	if pedido.request(ULTIMA, ["User-Agent: LongboardSerra", "Accept: application/vnd.github+json"]) != OK:
		pedido.queue_free()
		_falhar("Não consegui procurar agora.")

## Separado para ser testado sem internet.
func ler_release(dados: Variant, nome_arquivo: String) -> void:
	estado = Estado.PARADO
	url = ""
	if not dados is Dictionary:
		_dizer("Resposta inesperada. Tente depois.")
		return
	var tag: String = str(dados.get("tag_name", ""))
	var numero: int = int(tag.trim_prefix("1.")) if tag.begins_with("1.") and tag.trim_prefix("1.").is_valid_int() else 0
	var assets: Variant = dados.get("assets")
	if assets is Array and numero > 0 and compilacao_instalada() > 0 and numero > compilacao_instalada():
		for a in assets:
			if not a is Dictionary:
				continue
			var endereco: String = str(a.get("browser_download_url", ""))
			var digest: String = str(a.get("digest", "")) if a.get("digest") != null else ""
			if endereco == PREFIXO + tag + "/" + nome_arquivo and digest.begins_with("sha256:") and int(a.get("size", 0)) > 0:
				url = endereco
				versao = tag
				tamanho = int(a.get("size", 0))
				impressao = digest.trim_prefix("sha256:")
	if url.is_empty():
		_dizer("Você já está na versão mais nova.")
	else:
		estado = Estado.DISPONIVEL
		_dizer("Versão %s disponível." % versao)

func baixar() -> void:
	if estado != Estado.DISPONIVEL:
		return
	DirAccess.make_dir_recursive_absolute(PASTA)
	arquivo_local = PASTA + "/" + arquivo_da_plataforma()
	DirAccess.remove_absolute(arquivo_local)
	_download = HTTPRequest.new()
	_download.download_file = arquivo_local
	_download.timeout = 900.0
	_download.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_download)
	_download.request_completed.connect(func(resultado: int, codigo: int, _h: PackedStringArray, _c: PackedByteArray) -> void:
		terminar_download(resultado == HTTPRequest.RESULT_SUCCESS and codigo == 200))
	if _download.request(url, ["User-Agent: LongboardSerra"]) != OK:
		terminar_download(false)
		return
	progresso = 0.0
	estado = Estado.BAIXANDO
	_dizer("Baixando a versão %s... 0%%" % versao)

func _process(_dt: float) -> void:
	if estado != Estado.BAIXANDO or not is_instance_valid(_download):
		return
	var total: int = tamanho if tamanho > 0 else _download.get_body_size()
	if total <= 0:
		return
	var agora: float = clampf(float(_download.get_downloaded_bytes()) / total, 0.0, 1.0)
	if int(agora * 100) != int(progresso * 100):
		progresso = agora
		_dizer("Baixando a versão %s... %d%%" % [versao, int(agora * 100)])

func terminar_download(ok: bool) -> void:
	if is_instance_valid(_download):
		_download.queue_free()
	if ok and arquivo_confere(arquivo_local):
		progresso = 1.0
		estado = Estado.PRONTO
		_dizer("Versão %s baixada. Toque em Instalar." % versao)
	else:
		DirAccess.remove_absolute(arquivo_local)
		estado = Estado.DISPONIVEL
		_dizer("O download falhou ou o arquivo não confere. Tente de novo.")

func arquivo_confere(caminho: String) -> bool:
	if impressao.is_empty() or not FileAccess.file_exists(caminho):
		return false
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return false
	var tam: int = f.get_length()
	f.close()
	return tam == tamanho and FileAccess.get_sha256(caminho) == impressao

func instalar() -> void:
	if estado != Estado.PRONTO or not FileAccess.file_exists(arquivo_local):
		return
	if OS.has_feature("android"):
		if not Engine.has_singleton(INSTALADOR):
			_dizer("Não consegui abrir o instalador.")
			return
		var resposta: String = str(Engine.get_singleton(INSTALADOR).call("instalar", ProjectSettings.globalize_path(arquivo_local)))
		if resposta == "permissao":
			_dizer("Permita instalar apps pelo Longboard Serra, volte e toque em Instalar.")
		elif resposta != "ok":
			_dizer("Não consegui abrir o instalador.")
		else:
			_dizer("Confirme a instalação na tela do Android.")
	else:
		# Windows abre o instalador; no Linux o .deb abre na central de programas.
		OS.shell_open(ProjectSettings.globalize_path(arquivo_local))
		_dizer("Siga o instalador. Depois abra o jogo de novo.")
		if OS.has_feature("windows"):
			# o instalador precisa trocar o jogo aberto: fecha logo depois de abrir
			get_tree().create_timer(1.5, true).timeout.connect(func() -> void: get_tree().quit())

func _falhar(t: String) -> void:
	estado = Estado.PARADO
	_dizer(t)

func _dizer(t: String) -> void:
	texto = t
	mudou.emit()
