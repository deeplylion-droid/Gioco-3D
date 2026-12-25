extends SceneTree
var sk: Skeleton3D
var mod: PausaBambola
var testa: int
var tent: int
var prima_t := Quaternion.IDENTITY
var prima_k := Quaternion.IDENTITY
var fermi := 0
var fermi_tent := 0
var n := 0
var gesti := 0
var fase := -1
var veloce := 0.0
var usec := 0

func _initialize() -> void:
	sk = Skeleton3D.new()
	for d in [["radice", -1], ["petto", 0], ["collo", 1], ["testa", 2], ["mano_L", 1], ["mano_R", 1], ["tentacolo_01", 0]]:
		var i := sk.add_bone(d[0])
		if d[1] >= 0:
			sk.set_bone_parent(i, d[1])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)))
		sk.reset_bone_pose(i)
	root.add_child(sk)
	var ap := AnimationPlayer.new()
	sk.add_child(ap)
	ap.root_node = ap.get_path_to(sk)
	var a := Animation.new()
	a.length = 4.0
	a.loop_mode = Animation.LOOP_LINEAR
	for nome in ["petto", "collo", "testa", "mano_L", "mano_R", "tentacolo_01"]:
		var tr := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, NodePath(".:" + nome))
		for k in 41:
			var t := k * 0.1
			a.rotation_track_insert_key(tr, t, Quaternion(Vector3.RIGHT, deg_to_rad(15.0 * sin(TAU * t / 4.0))))
	var lib := AnimationLibrary.new()
	lib.add_animation(&"onda", a)
	ap.add_animation_library(&"", lib)
	mod = PausaBambola.new()
	sk.add_child(mod)
	mod.gesto.connect(func(_x): gesti += 1)
	testa = sk.find_bone("testa")
	tent = sk.find_bone("tentacolo_01")
	ap.play(&"onda")
	mod.modification_processed.connect(_letto)

func _letto() -> void:
	var qt := sk.get_bone_pose_rotation(testa)
	var qk := sk.get_bone_pose_rotation(tent)
	if n > 5:
		var d := qt.angle_to(prima_t)
		veloce = maxf(veloce, rad_to_deg(d) * 60.0)
		if d < deg_to_rad(0.02): fermi += 1
		if qk.angle_to(prima_k) < deg_to_rad(0.02): fermi_tent += 1
	prima_t = qt
	prima_k = qk
	n += 1

func _process(_d: float) -> bool:
	if fase == -1:
		mod.prepara(sk, ["collo", "testa", "mano_L", "mano_R"], 7)
		n = 0; fermi = 0; fermi_tent = 0
		fase = 0
		return false
	if n >= 1800 and fase == 0:
		print("bambola: %d fotogrammi, testa ferma %.0f%%, tentacolo fermo %.0f%%, gesti %d in 30 s, punta %.0f gradi al secondo" % [n, 100.0 * fermi / n, 100.0 * fermi_tent / n, gesti, veloce])
		fase = 1; n = 0; fermi = 0; fermi_tent = 0; gesti = 0; veloce = 0.0
		mod.quanto = 0.0
	elif n >= 1800 and fase == 1:
		print("mare (quanto 0): testa ferma %.0f%%, tentacolo fermo %.0f%%, punta %.0f gradi al secondo" % [100.0 * fermi / n, 100.0 * fermi_tent / n, veloce])
		var t0 := Time.get_ticks_usec()
		for i in 2000: mod._process_modification_with_delta(0.016)
		print("costo per 4 ossa: %.1f usec a fotogramma" % ((Time.get_ticks_usec() - t0) / 2000.0))
		return true
	return false
