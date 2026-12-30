extends Node
## Som feito na hora, sem arquivos: vento, rodas no asfalto, slide, batidas e o bip da largada.
## Um só gerador de 16 kHz, leve para o PC fraco e para o celular.

const TAXA: float = 16000.0

var velocidade: float = 0.0     # 0 a 1 (fração da máxima)
var slide: float = 0.0          # 0 a 1
var rodando: bool = false       # há descida em andamento
var volume: float = 0.8

var _player: AudioStreamPlayer
var _gen: AudioStreamGeneratorPlayback
var _rng := RandomNumberGenerator.new()
var _lp_vento: float = 0.0
var _lp_vento2: float = 0.0
var _lp_roda: float = 0.0
var _bp_a: float = 0.0
var _bp_b: float = 0.0
var _fase_chiado: float = 0.0
var _fase_bip: float = 0.0
var _bip_freq: float = 0.0
var _bip_resta: float = 0.0
var _batida: float = 0.0
var _fase_junta: float = 0.0
var _vel_suave: float = 0.0
var _slide_suave: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = TAXA
	stream.buffer_length = 0.15
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	add_child(_player)
	_player.play()
	_gen = _player.get_stream_playback()

func bip(final: bool = false) -> void:
	_bip_freq = 1320.0 if final else 880.0
	_bip_resta = 0.35 if final else 0.16

func bater(forca: float) -> void:
	_batida = maxf(_batida, clampf(forca, 0.0, 1.0))

func _process(_dt: float) -> void:
	if _gen == null:
		return
	var n: int = _gen.get_frames_available()
	if n <= 0:
		return
	var alvo_v: float = velocidade if rodando else 0.0
	var alvo_s: float = slide if rodando else 0.0
	var buf := PackedVector2Array()
	buf.resize(n)
	for i in n:
		_vel_suave += (alvo_v - _vel_suave) * 0.0006
		_slide_suave += (alvo_s - _slide_suave) * 0.002
		var ruido: float = _rng.randf() * 2.0 - 1.0
		# vento: ruído passado por dois filtros, sobe com o quadrado da velocidade
		_lp_vento += (ruido - _lp_vento) * (0.04 + _vel_suave * 0.12)
		_lp_vento2 += (_lp_vento - _lp_vento2) * 0.3
		var vento: float = _lp_vento2 * _vel_suave * _vel_suave * 1.6
		# rodas: ronco grave e as juntas do asfalto passando
		_lp_roda += (ruido - _lp_roda) * 0.015
		_fase_junta += (_vel_suave * 34.0 / 7.0) / TAXA
		var junta: float = 0.0
		if _fase_junta >= 1.0:
			_fase_junta -= 1.0
		if _fase_junta < 0.004:
			junta = ruido * 0.5
		var rodas: float = (_lp_roda * 2.2 + junta) * minf(_vel_suave * 3.0, 1.0) * 0.35
		# slide: chiado agudo do uretano raspando
		_bp_a += (ruido - _bp_a) * 0.5
		_bp_b += (_bp_a - _bp_b) * 0.35
		_fase_chiado = fmod(_fase_chiado + (820.0 + _rng.randf() * 60.0) / TAXA, 1.0)
		var chiado: float = ((_bp_a - _bp_b) * 0.8 + sin(_fase_chiado * TAU) * 0.25) * _slide_suave * 0.6
		# batida e bip
		var pancada: float = 0.0
		if _batida > 0.001:
			pancada = ruido * _batida * 0.9
			_batida *= 0.9993
		var tom: float = 0.0
		if _bip_resta > 0.0:
			_fase_bip = fmod(_fase_bip + _bip_freq / TAXA, 1.0)
			tom = sin(_fase_bip * TAU) * 0.35
			_bip_resta -= 1.0 / TAXA
		var amostra: float = clampf((vento + rodas + chiado + pancada + tom) * volume, -1.0, 1.0)
		buf[i] = Vector2(amostra, amostra)
	_gen.push_buffer(buf)
