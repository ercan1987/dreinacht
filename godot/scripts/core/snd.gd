extends Node
## Musik mit Überblendung, Umgebungsklang und Soundeffekte.
var _m: Array[AudioStreamPlayer] = []
var _cur := 0
var _song := ""
var _amb: AudioStreamPlayer
var _amb_name := ""
var _pool: Array[AudioStreamPlayer] = []
var _last := {}
var vol_m := 0.7
var vol_s := 0.8
var duck := 0.0
const M_GAIN := {"boss": -5.0, "finale": -4.0, "gruft": -6.0, "versunken": -6.0, "dom": -7.0, "stube": -8.0}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_m.append(p)
	_amb = AudioStreamPlayer.new()
	add_child(_amb)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

func _process(d: float) -> void:
	duck = maxf(0.0, duck - d)
	for i in 2:
		var on := i == _cur and _song != ""
		var target := (M_GAIN.get(_song, -6.0) as float) + linear_to_db(maxf(0.001, vol_m)) - (16.0 if duck > 0.0 else 0.0) if on else -60.0
		_m[i].volume_db = move_toward(_m[i].volume_db, target, d * (45.0 if on else 30.0))
		if not on and _m[i].playing and _m[i].volume_db <= -59.0:
			_m[i].stop()
	_amb.volume_db = linear_to_db(maxf(0.001, vol_s)) - 11.0

func music(n: String) -> void:
	if n == _song:
		return
	_song = n
	_cur = 1 - _cur
	if n == "":
		return
	var st := load("res://assets/music/%s.ogg" % n) as AudioStreamOggVorbis
	st.loop = true
	_m[_cur].stream = st
	_m[_cur].volume_db = -40.0
	_m[_cur].play()

func jingle(n: String, secs := 4.0) -> void:
	duck = secs
	_play("res://assets/music/%s.ogg" % n, 0.0, 1.0)

func ambient(n: String) -> void:
	if n == _amb_name:
		return
	_amb_name = n
	if n == "":
		_amb.stop()
		return
	var st := load("res://assets/sfx/%s.ogg" % n) as AudioStreamOggVorbis
	st.loop = true
	_amb.stream = st
	_amb.play()

func sfx(n: String, db := 0.0, vary := 0.06) -> void:
	var t := Time.get_ticks_msec()
	if t - (_last.get(n, -999) as int) < 35:
		return
	_last[n] = t
	_play("res://assets/sfx/%s.ogg" % n, db, randf_range(1.0 - vary, 1.0 + vary))

func _play(path: String, db: float, pitch: float) -> void:
	for p in _pool:
		if not p.playing:
			p.stream = load(path)
			p.volume_db = db + linear_to_db(maxf(0.001, vol_s)) - 3.0
			p.pitch_scale = pitch
			p.play()
			return
