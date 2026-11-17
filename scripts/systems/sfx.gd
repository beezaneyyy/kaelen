extends Node
## Audio procedural (autoload "Sfx").
## Todos os sons sao sintetizados em codigo na inicializacao, portanto o
## projeto nao depende de nenhum arquivo de audio externo.

const RATE := 22050

var _sounds := {}
var _music_streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _music: AudioStreamPlayer
var _current_music := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -12.0
	add_child(_music)
	_build_sounds()
	_build_music()


func play(sound: String, volume_db := 0.0, pitch_var := 0.08) -> void:
	if not _sounds.has(sound):
		return
	var p: AudioStreamPlayer = null
	for candidate in _players:
		if not candidate.playing:
			p = candidate
			break
	if p == null:
		p = _players[_next_player]
		_next_player = (_next_player + 1) % _players.size()
	p.stream = _sounds[sound]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


func play_music(track: String) -> void:
	if track == _current_music:
		return
	_current_music = track
	if track == "" or not _music_streams.has(track):
		_music.stop()
		return
	_music.stream = _music_streams[track]
	_music.play()


# ------------------------------------------------------------ sintese

func _synth(dur: float, f0: float, f1: float, wave: int, noise: float, vol := 0.6, decay := 1.5) -> PackedFloat32Array:
	# wave: 0 seno, 1 quadrada, 2 serra, 3 triangulo
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(f0, f1, t) / RATE
		var p := fmod(phase, 1.0)
		var v := 0.0
		if wave == 0:
			v = sin(p * TAU)
		elif wave == 1:
			v = 1.0 if p < 0.5 else -1.0
		elif wave == 2:
			v = p * 2.0 - 1.0
		else:
			v = 4.0 * absf(p - 0.5) - 1.0
		lp = lerpf(lp, randf() * 2.0 - 1.0, 0.3)
		v = lerpf(v, lp * 1.6, noise)
		var env := minf(1.0, t * dur / 0.004) * pow(1.0 - t, decay)
		out[i] = v * env * vol
	return out


func _mix(a: PackedFloat32Array, b: PackedFloat32Array, offset := 0) -> PackedFloat32Array:
	var out := a.duplicate()
	if out.size() < b.size() + offset:
		out.resize(b.size() + offset)
	for i in b.size():
		out[i + offset] += b[i]
	return out


func _seq(parts: Array, gap := 0.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var silence := PackedFloat32Array()
	silence.resize(int(gap * RATE))
	for p in parts:
		out.append_array(p)
		out.append_array(silence)
	return out


func _stream(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


func _build_sounds() -> void:
	_sounds["jump"] = _stream(_synth(0.12, 220, 520, 1, 0.0, 0.25, 1.2))
	_sounds["swing"] = _stream(_synth(0.14, 900, 300, 0, 0.85, 0.5, 1.4))
	_sounds["hit"] = _stream(_mix(_synth(0.12, 160, 60, 0, 0.2, 0.7, 2.0), _synth(0.06, 800, 400, 1, 0.6, 0.25)))
	_sounds["clank"] = _stream(_mix(_synth(0.2, 1400, 1300, 3, 0.1, 0.35, 2.5), _synth(0.2, 2210, 2200, 0, 0.0, 0.2, 3.0)))
	_sounds["hurt"] = _stream(_synth(0.28, 300, 90, 2, 0.3, 0.5, 1.2))
	_sounds["death"] = _stream(_synth(0.9, 260, 40, 2, 0.4, 0.55, 1.0))
	_sounds["dash"] = _stream(_synth(0.22, 300, 1400, 0, 0.9, 0.45, 1.3))
	_sounds["impact"] = _stream(_mix(_synth(0.6, 110, 30, 0, 0.15, 0.9, 1.4), _synth(0.35, 400, 100, 0, 1.0, 0.5, 2.0)))
	_sounds["shield"] = _stream(_mix(_synth(0.5, 300, 600, 3, 0.4, 0.3, 1.0), _synth(0.5, 450, 900, 0, 0.0, 0.2, 1.0)))
	_sounds["block"] = _stream(_synth(0.15, 600, 500, 3, 0.5, 0.35, 2.0))
	_sounds["enemy_die"] = _stream(_synth(0.3, 400, 80, 1, 0.7, 0.45, 1.5))
	_sounds["fire"] = _stream(_synth(0.3, 200, 120, 0, 0.9, 0.4, 1.2))
	_sounds["steam"] = _stream(_synth(0.5, 3000, 2500, 0, 1.0, 0.25, 0.8))
	_sounds["denied"] = _stream(_synth(0.1, 120, 110, 1, 0.0, 0.2, 1.0))
	_sounds["select"] = _stream(_synth(0.06, 660, 880, 1, 0.0, 0.18, 1.0))
	_sounds["break"] = _stream(_mix(_synth(0.5, 90, 40, 2, 0.8, 0.7, 1.2), _synth(0.3, 1200, 600, 3, 0.5, 0.25, 2.0)))
	_sounds["roar"] = _stream(_mix(_synth(1.0, 70, 55, 2, 0.45, 0.6, 0.8), _synth(1.0, 105, 80, 1, 0.3, 0.25, 0.8)))
	_sounds["boss_die"] = _stream(_mix(_synth(1.8, 90, 25, 2, 0.6, 0.8, 0.9), _synth(1.2, 600, 60, 0, 1.0, 0.4, 1.0)))
	_sounds["checkpoint"] = _stream(_seq([_synth(0.15, 523, 523, 3, 0.0, 0.35), _synth(0.3, 784, 784, 3, 0.0, 0.35)]))
	_sounds["victory"] = _stream(_seq([
		_synth(0.18, 262, 262, 1, 0.0, 0.25), _synth(0.18, 330, 330, 1, 0.0, 0.25),
		_synth(0.18, 392, 392, 1, 0.0, 0.25), _synth(0.7, 523, 523, 1, 0.0, 0.3, 1.0)]))


func _build_music() -> void:
	var dur := 4.0
	var n := int(dur * RATE)
	# Ambiente: zumbido grave de maquinas + rumor + batidas metalicas distantes.
	var amb := PackedFloat32Array()
	amb.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, randf() * 2.0 - 1.0, 0.02)
		var hum := sin(t * TAU * 55.0) * 0.22 + sin(t * TAU * 82.5) * 0.08
		hum *= 0.75 + 0.25 * sin(t * TAU * 0.5)
		var beat_t := fmod(t, 2.0)
		var clank := sin(t * TAU * 340.0) * exp(-beat_t * 18.0) * 0.12
		amb[i] = hum + lp * 0.9 + clank
	_music_streams["ambient"] = _stream(amb, true)

	# Chefe: bumbo a 120 bpm, baixo pulsante e drone.
	var boss := PackedFloat32Array()
	boss.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var bt := fmod(t, 0.5)
		phase += (40.0 + 90.0 * exp(-bt * 30.0)) / RATE
		var kick := sin(phase * TAU) * exp(-bt * 9.0) * 0.55
		var step := int(t / 0.25) % 16
		var note := 55.0 if step < 8 else 65.4
		var bass_env := exp(-fmod(t, 0.25) * 10.0) if step % 2 == 1 else 0.0
		var bass := (fmod(t * note, 1.0) * 2.0 - 1.0) * bass_env * 0.22
		var drone := sin(t * TAU * 27.5) * 0.15
		boss[i] = kick + bass + drone
	_music_streams["boss"] = _stream(boss, true)

	# Final: acordes lentos e calmos.
	var calm := PackedFloat32Array()
	calm.resize(n * 2)
	var chords := [[220.0, 277.2, 329.6], [196.0, 246.9, 293.7]]
	for i in calm.size():
		var t := float(i) / RATE
		var c: Array = chords[int(t / 4.0) % 2]
		var lt := fmod(t, 4.0)
		var env := minf(lt / 1.0, 1.0) * minf((4.0 - lt) / 1.0, 1.0)
		var v := 0.0
		for f in c:
			v += sin(t * TAU * f) * 0.09
		calm[i] = v * env
	_music_streams["calm"] = _stream(calm, true)


func _exit_tree() -> void:
	_music.stop()
	for p in _players:
		p.stop()
