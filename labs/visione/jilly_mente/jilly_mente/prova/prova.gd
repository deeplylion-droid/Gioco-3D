extends SceneTree
var sk: Skeleton3D
var mod: ScattoBambola
var testa: int
var tent: int
var prima_t := Quaternion.IDENTITY
var prima_k := Quaternion.IDENTITY
var fermi := 0
var fermi_tent := 0
var n := 0
var tic := 0
var massimo_errore := 0.0
var fase := 0

func _initialize() -> void:
	sk = Skeleton3D.new()
	sk.name = "Skeleton3D"
	for d in [["radice", -1], ["petto", 0], ["testa", 1], ["tentacolo_01", 0]]:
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
	for nome in ["petto", "testa", "tentacolo_01"]:
		var tr := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr, NodePath(".:" + nome))
		for k in 41:
			var t := k * 0.1
			a.rotation_track_insert_key(tr, t, Quaternion(Vector3.RIGHT, deg_to_rad(15.0 * sin(TAU * t / 4.0))))
	var lib := AnimationLibrary.new()
	lib.add_animation(&"onda", a)
	ap.add_animation_library(&"", lib)
	mod = ScattoBambola.new()
	sk.add_child(mod)
	mod.prepara(["petto", "testa"], 7)
	mod.tic.connect(func(_x): tic += 1)
	testa = sk.find_bone("testa")
	tent = sk.find_bone("tentacolo_01")
	ap.play(&"onda")
	sk.skeleton_updated.connect(_letto)

func _letto() -> void:
	var qt := sk.get_bone_pose_rotation(testa)
	var qk := sk.get_bone_pose_rotation(tent)
	if n > 5:
		if qt.angle_to(prima_t) < deg_to_rad(0.02): fermi += 1
		if qk.angle_to(prima_k) < deg_to_rad(0.02): fermi_tent += 1
	prima_t = qt
	prima_k = qk
	n += 1

func _process(_d: float) -> bool:
	if n >= 600 and fase == 0:
		print("bambola: fotogrammi %d, testa ferma %.0f%%, tentacolo fermo %.0f%%, tic %d" % [n, 100.0 * fermi / n, 100.0 * fermi_tent / n, tic])
		fase = 1; n = 0; fermi = 0; fermi_tent = 0; tic = 0
		mod.quanto = 0.0
	elif n >= 600 and fase == 1:
		print("mare (quanto 0): testa ferma %.0f%%, tentacolo fermo %.0f%%" % [100.0 * fermi / n, 100.0 * fermi_tent / n])
		# il costo su 50 ossa finte
		var t0 := Time.get_ticks_usec()
		for i in 1000: mod._process_modification()
		print("costo per 2 ossa: %.2f usec" % ((Time.get_ticks_usec() - t0) / 1000.0))
		return true
	return false
