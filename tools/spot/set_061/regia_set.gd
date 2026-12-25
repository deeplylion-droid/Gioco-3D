extends "res://scripts/spot/regia_spot.gd"
## Rigira solo i fotogrammi chiesti dello spot, nel set vero della 0.6.1 (quello con cui è stato girato il video approvato), con le
## figure dei semi dentro la sala. Il tempo scorre uguale: i fotogrammi che non servono non si disegnano.
## Uso: ... --fixed-fps 30 --script res://tests/run.gd -- res://scripts/spot/regia_set.gd <segmento> <preparazione> <cartella>
##      <A|B|0 senza figure> <da-a[,da-a...] fotogrammi dello spot> [bagnino]

const SCALDA := 14
## L'inquadratura del bagnino: bassa, dal bordo, con la piscina e i giochi dietro; si avvicina appena.
static var CAM_DA := Vector3(11.05, 1.50, 5.55)
static var CAM_A := Vector3(10.8, 1.42, 5.3)
static var GUARDA := Vector3(8.55, 0.68, 2.65)
var _dove := ""
var _chi := "0"
var _fatti := {}
var _tratti := []
var _f := 0
var _figure: Node3D
var _bagnino := false


func _ready() -> void:
	super()
	var a := Array(OS.get_cmdline_user_args()).filter(func(x: String): return not x.ends_with(".gd"))
	_dove = a[2]
	_chi = a[3]
	for r in String(a[4]).split(","):
		_tratti.append([int(r.get_slice("-", 0)), int(r.get_slice("-", 1))])
	_bagnino = a.size() > 5
	var prove := JSON.parse_string(OS.get_environment("PROVE")) as Dictionary if OS.get_environment("PROVE") != "" else {}
	for k: String in prove:
		var v: Variant = prove[k]
		if v is Array:
			v = Vector3(v[0], v[1], v[2])
		if k in ["CAM_DA", "CAM_A", "GUARDA"]:
			set(k, v)
		else:
			(load("res://scripts/spot/figure_set.gd") as GDScript).set(k, v)
	DirAccess.make_dir_recursive_absolute(_dove)
	if _chi != "0":
		_figure = (load("res://scripts/spot/figure_set.gd") as GDScript).new()
		_figure.set(&"settima", _chi == "B")
		_figure.set(&"bagnino", _bagnino)
		_scena.add_child(_figure)
		_figure.set(&"voltati", OS.get_environment("VOLTATI") != "")
	print("SET pronto a %d s" % (Time.get_ticks_msec() / 1000))
	RenderingServer.frame_post_draw.connect(_salva)


func _process(delta: float) -> void:
	_t += delta
	var q := maxf(_t, 0.0)
	_muovi(0.0 if _bagnino else q)
	var da := 16.6 if _bagnino else _inizio
	_f = roundi((da + q) * 30.0)
	if _figure:
		_figure.call(&"a_tempo", da + q)
	if _bagnino:
		var u := q / 2.4
		_cam.global_position = CAM_DA.lerp(CAM_A, u)
		_cam.look_at(GUARDA, Vector3.UP)
		_cam.fov = 43.0
	if OS.get_environment("VOLTATI") != "":     # il guasto: un'altra ripresa, stretta su di loro
		_cam.global_position = Vector3(-1.9, 2.35, 17.2)
		_cam.look_at(Vector3(-0.15, 1.36, 12.4), Vector3.UP)
		_cam.fov = 31.0
	var serve := false
	var finito := true
	for r in _tratti:
		serve = serve or (_f >= r[0] - SCALDA and _f <= r[1])
		finito = finito and _f > r[1]
	RenderingServer.render_loop_enabled = serve
	if finito:
		print("SET fatto a %d s" % (Time.get_ticks_msec() / 1000))
		OS.kill(OS.get_process_id())


func _salva() -> void:
	if _t < 0.0 or _fatti.has(_f):
		return
	for r in _tratti:
		if _f >= r[0] and _f <= r[1]:
			_fatti[_f] = true
			get_viewport().get_texture().get_image().save_png(_dove.path_join("%04d.png" % _f))
			print("SET %d a %d s" % [_f, Time.get_ticks_msec() / 1000])
