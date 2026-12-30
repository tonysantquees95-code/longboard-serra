extends Node
## Tudo o que o jogo guarda no aparelho: carreira, recordes, ajustes, conta e o que já foi visto.
## Grava num arquivo temporário e só depois troca, para um desligamento no meio não estragar o save.
## A senha nunca é guardada; só o token de sessão do Vetorial ID.

signal mudou

var caminho: String = "user://longboard_serra.cfg"

var desbloqueadas: int = 1
var recordes: Dictionary = {}
var ajustes: Dictionary = {}
var conta: Dictionary = {}
var novidades_vistas: Array = []
var guia_visto: bool = false
var primeira_vez: bool = true

const AJUSTES_PADRAO: Dictionary = {
	"qualidade": "auto",   # auto, leve, normal, alta
	"volume": 0.8,         # 0 a 1
	"vibrar": true,
	"inclinar": false,
	"sensibilidade": 1.0,  # 0.6 a 1.6
}

func _ready() -> void:
	if OS.has_feature("testes"):
		caminho = "user://teste_longboard.cfg"
	carregar()

func carregar() -> void:
	ajustes = AJUSTES_PADRAO.duplicate()
	var cfg := ConfigFile.new()
	# arquivo estragado pode "abrir" vazio: sem a seção da carreira, usa a cópia anterior
	var ok: bool = cfg.load(caminho) == OK and cfg.has_section("carreira")
	if not ok and FileAccess.file_exists(caminho + ".bak"):
		cfg = ConfigFile.new()
		ok = cfg.load(caminho + ".bak") == OK and cfg.has_section("carreira")
	primeira_vez = not ok
	if not ok:
		return
	desbloqueadas = clampi(int(cfg.get_value("carreira", "desbloqueadas", 1)), 1, Dados.SERRAS.size())
	var r: Variant = cfg.get_value("recordes", "tempos", {})
	recordes = r if r is Dictionary else {}
	var a: Variant = cfg.get_value("ajustes", "valores", {})
	if a is Dictionary:
		for k in AJUSTES_PADRAO:
			if a.has(k) and typeof(a[k]) == typeof(AJUSTES_PADRAO[k]):
				ajustes[k] = a[k]
	var c: Variant = cfg.get_value("conta", "dados", {})
	conta = c if c is Dictionary else {}
	var n: Variant = cfg.get_value("vistos", "novidades", [])
	novidades_vistas = n if n is Array else []
	guia_visto = bool(cfg.get_value("vistos", "guia", false))

func salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("carreira", "desbloqueadas", desbloqueadas)
	cfg.set_value("recordes", "tempos", recordes)
	cfg.set_value("ajustes", "valores", ajustes)
	cfg.set_value("conta", "dados", conta)
	cfg.set_value("vistos", "novidades", novidades_vistas)
	cfg.set_value("vistos", "guia", guia_visto)
	var tmp: String = caminho + ".tmp"
	if cfg.save(tmp) != OK:
		return
	if FileAccess.file_exists(caminho):
		DirAccess.copy_absolute(caminho, caminho + ".bak")
	DirAccess.rename_absolute(tmp, caminho)
	mudou.emit()

func ajuste(nome: String) -> Variant:
	return ajustes.get(nome, AJUSTES_PADRAO.get(nome))

func definir(nome: String, valor: Variant) -> void:
	ajustes[nome] = valor
	salvar()

## Novidades que ainda não foram vistas. Na primeira instalação nada aparece (tudo vira visto).
func novidades_pendentes() -> Array:
	var pendentes: Array = []
	for n in Dados.NOVIDADES:
		if not novidades_vistas.has(n["id"]):
			pendentes.append(n)
	return pendentes

func marcar_novidades_vistas() -> void:
	for n in Dados.NOVIDADES:
		if not novidades_vistas.has(n["id"]):
			novidades_vistas.append(n["id"])
	salvar()

func chave_recorde(modo_idx: int, serra_idx: int) -> String:
	return "%d_%d" % [modo_idx, serra_idx]

## Devolve true quando o tempo é um recorde novo (e já grava).
func registrar_tempo(modo_idx: int, serra_idx: int, tempo: float) -> bool:
	var chave: String = chave_recorde(modo_idx, serra_idx)
	if recordes.has(chave) and float(recordes[chave]) <= tempo:
		return false
	recordes[chave] = tempo
	salvar()
	return true

func liberar_ate(serra_idx: int) -> void:
	desbloqueadas = maxi(desbloqueadas, mini(serra_idx + 2, Dados.SERRAS.size()))
	salvar()

func apagar_tudo() -> void:
	for p in [caminho, caminho + ".bak", caminho + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	desbloqueadas = 1
	recordes = {}
	ajustes = AJUSTES_PADRAO.duplicate()
	conta = {}
	novidades_vistas = []
	guia_visto = false
	primeira_vez = true
