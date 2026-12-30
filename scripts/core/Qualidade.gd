class_name Qualidade
extends RefCounted
## Perfis de imagem. "leve" é para o notebook sem placa de vídeo e celulares básicos.

const PERFIS: Dictionary = {
	"leve": {"sombra": false, "cascatas": 1, "dist_sombra": 0.0, "msaa": Viewport.MSAA_DISABLED, "escala": 0.75,
		"textura": 64, "arvores": 0.45, "nuvens": 4, "brilho": false, "relevo": false, "longe": 650.0, "particulas": 16, "terreno": 12.0},
	"normal": {"sombra": true, "cascatas": 1, "dist_sombra": 90.0, "msaa": Viewport.MSAA_2X, "escala": 1.0,
		"textura": 128, "arvores": 0.75, "nuvens": 7, "brilho": false, "relevo": true, "longe": 1000.0, "particulas": 28, "terreno": 8.0},
	"alta": {"sombra": true, "cascatas": 2, "dist_sombra": 200.0, "msaa": Viewport.MSAA_4X, "escala": 1.0,
		"textura": 256, "arvores": 1.0, "nuvens": 10, "brilho": true, "relevo": true, "longe": 1400.0, "particulas": 42, "terreno": 6.0},
}

const NOMES: Dictionary = {"auto": "Automática", "leve": "Leve", "normal": "Normal", "alta": "Alta"}

## "auto" escolhe pelo aparelho: até 4 núcleos ou sem placa de vídeo dedicada fica no leve.
static func resolver(escolha: String) -> String:
	if PERFIS.has(escolha):
		return escolha
	var nucleos: int = OS.get_processor_count()
	var placa: String = RenderingServer.get_video_adapter_name().to_lower()
	var integrada: bool = placa.contains("intel") or placa.contains("llvmpipe") or placa.contains("mesa") or placa.contains("swiftshader")
	if nucleos <= 4 or (not OS.has_feature("mobile") and integrada):
		return "leve"
	return "normal"

static func perfil(escolha: String) -> Dictionary:
	return PERFIS[resolver(escolha)]

static func aplicar_viewport(vp: Viewport, p: Dictionary) -> void:
	vp.msaa_3d = p["msaa"]
	vp.scaling_3d_scale = p["escala"]
