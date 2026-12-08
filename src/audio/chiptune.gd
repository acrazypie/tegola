extends Node
## Tiny procedural chiptune: sound effects and a gentle pentatonic music loop,
## all synthesised at startup into AudioStreamWAVs (no audio files needed).

const RATE := 16000
const SQUARE := 0
const TRIANGLE := 1
const SINE := 2
const SAW := 3
## A minor pentatonic, a little lower and slower than before: a night-time lullaby.
const SCALE := [220.0, 261.6, 293.7, 329.6, 392.0, 440.0, 523.3, 587.3]
const BASS := [110.0, 87.3, 98.0, 82.4]
const BEAT := 0.6

## Music plays only while this is true. Volumes come from the Music and Effects buses.
var active := false
var music_on := true

var _sfx: Dictionary = {}
var _notes: Dictionary = {}
## Music notes still waiting to be synthesised, one per frame to avoid a hitch.
var _pending: Array = []
var _sfx_players: Array[AudioStreamPlayer] = []
var _music_players: Array[AudioStreamPlayer] = []
var _clock := 0.0
var _beat := 0


func _ready() -> void:
	for i in 8:
		_sfx_players.append(_player(-4.0, &"Effects"))
	for i in 6:
		_music_players.append(_player(-8.0, &"Music"))
	# Each voice: [start Hz, end Hz (0 = steady), seconds, wave, volume, delay].
	_sfx["tok"] = _render([[520, 260, 0.12, SQUARE, 0.1, 0.0], [1200, 700, 0.05, SQUARE, 0.05, 0.0]])
	_sfx["bonk"] = _render([[300, 110, 0.2, SQUARE, 0.22, 0.0], [900, 500, 0.08, SQUARE, 0.06, 0.0]])
	_sfx["pop"] = _render([[400, 1400, 0.2, SQUARE, 0.1, 0.0], [880, 0, 0.35, SQUARE, 0.08, 0.08]])
	_sfx["chime"] = _render([[784, 0, 0.4, SQUARE, 0.08, 0.0], [1175, 0, 0.5, SQUARE, 0.07, 0.09]])
	_sfx["fanfare"] = _render([[523, 0, 0.8, SQUARE, 0.07, 0.0], [659, 0, 0.8, SQUARE, 0.07, 0.12], [784, 0, 0.8, SQUARE, 0.07, 0.24], [1047, 0, 0.8, SQUARE, 0.07, 0.36]])
	_sfx["jump"] = _render([[330, 620, 0.12, SQUARE, 0.07, 0.0]])
	_sfx["whoosh"] = _render([[240, 120, 0.08, TRIANGLE, 0.06, 0.0]])
	_sfx["crack"] = _render([[200, 60, 0.3, SAW, 0.08, 0.0]])
	_sfx["scrap"] = _render([[1318, 1760, 0.06, SQUARE, 0.05, 0.0], [1760, 0, 0.12, SINE, 0.08, 0.05]])
	for f in SCALE:
		_pending.append(["n%d" % int(f), [[f, 0, 1.4, SINE, 0.22, 0.0]], true])
	for f in BASS:
		_pending.append(["b%d" % int(f), [[f, 0, 3.8, TRIANGLE, 0.22, 0.0]], false])


## Plays a sound effect by name: tok, bonk, pop, chime, fanfare, jump, whoosh, crack, scrap.
func play(sound: String) -> void:
	if _sfx.has(sound):
		_play_on(_sfx_players, _sfx[sound])


func _process(delta: float) -> void:
	if not _pending.is_empty():
		var job: Array = _pending.pop_front()
		_notes[job[0]] = _render(job[1], job[2])
	if not active or not music_on:
		return
	_clock += delta
	while _clock >= BEAT:
		_clock -= BEAT
		if _beat % 8 == 0:
			_play_note("b%d" % int(BASS[(_beat / 8) % BASS.size()]))
		if randf() < 0.5:
			_play_note("n%d" % int(SCALE[randi() % SCALE.size()]))
		_beat += 1


func _play_note(key: String) -> void:
	if _notes.has(key):
		_play_on(_music_players, _notes[key])


func _player(volume_db: float, bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = volume_db
	p.bus = bus
	add_child(p)
	return p


func _play_on(pool: Array[AudioStreamPlayer], stream: AudioStream) -> void:
	for p in pool:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	pool[0].stream = stream
	pool[0].play()


## Synthesises voices into one mono 16-bit WAV. `echo` adds a soft feedback delay.
func _render(voices: Array, echo: bool = false) -> AudioStreamWAV:
	var length := 0.0
	for v in voices:
		length = maxf(length, float(v[5]) + float(v[2]))
	var n := int((length + (0.9 if echo else 0.05)) * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for v in voices:
		var f1: float = v[0]
		var f2: float = v[1]
		var dur: float = v[2]
		var wave: int = v[3]
		var vol: float = v[4]
		var start := int(float(v[5]) * RATE)
		var count := int(dur * RATE)
		var phase := 0.0
		for i in count:
			var t := float(i) / RATE
			var f := f1 if f2 <= 0.0 else f1 * pow(f2 / f1, t / dur)
			phase = fmod(phase + f / RATE, 1.0)
			var s := 0.0
			if wave == SQUARE:
				s = 1.0 if phase < 0.5 else -1.0
			elif wave == TRIANGLE:
				s = 4.0 * absf(phase - 0.5) - 1.0
			elif wave == SAW:
				s = 2.0 * phase - 1.0
			else:
				s = sin(phase * TAU)
			var env := vol * t / 0.01 if t < 0.01 else vol * pow(0.0001 / vol, (t - 0.01) / maxf(dur - 0.01, 0.001))
			var idx := start + i
			if idx < n:
				buf[idx] += s * env
	if echo:
		var d := int(0.42 * RATE)
		for i in range(d, n):
			buf[i] += buf[i - d] * 0.35
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
