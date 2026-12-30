class_name Pista
extends RefCounted
## Forma da estrada de uma serra: centro, direção, lado, inclinação e curvatura a cada metro.
## Sem nós nem desenho: pode ser usada nos testes e pela física.

var cfg: Dictionary
var comprimento: float

func _init(config: Dictionary) -> void:
	cfg = config
	comprimento = float(cfg["comprimento"])

func centro_em(dist: float) -> Vector3:
	var t: float = clampf(dist / comprimento, 0.0, 1.0)
	var f: float = float(cfg["freq"])
	var curva: float = float(cfg["curva"])
	var x: float = sin(dist * f) * curva + sin(dist * f * 2.7 + 1.3) * curva * 0.35
	var y: float = -float(cfg["queda"]) * t + sin(t * PI * 4.0) * float(cfg["aclive"]) * sin(t * PI)
	return Vector3(x, y, -dist)

func tangente_em(dist: float) -> Vector3:
	return (centro_em(dist + 2.0) - centro_em(maxf(dist - 2.0, 0.0))).normalized()

func lado_em(dist: float) -> Vector3:
	var tg: Vector3 = tangente_em(dist)
	return Vector3(-tg.z, 0.0, tg.x).normalized()

func pos_em(dist: float, lat: float, altura: float = 0.0) -> Vector3:
	return centro_em(dist) + lado_em(dist) * lat + Vector3.UP * altura

## Subida (+) ou descida (-) por metro andado.
func inclinacao_em(dist: float) -> float:
	return (centro_em(dist + 4.0).y - centro_em(maxf(dist - 4.0, 0.0)).y) / 8.0

func curvatura_em(dist: float) -> float:
	return (centro_em(dist + 12.0).x - 2.0 * centro_em(dist).x + centro_em(maxf(dist - 12.0, 0.0)).x) / 144.0

func base_em(dist: float) -> Basis:
	return Basis.looking_at(tangente_em(dist), Vector3.UP)
