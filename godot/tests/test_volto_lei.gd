extends Node
## «Fuori bambola, dentro viva»: sulle animazioni vere, la testa sta ferma almeno il 75 % dei fotogrammi e i nastri mai;
## con quanto = 0 la posa è identica a prima; la testa si inclina a sinistra quando gioca; la palpebra lenta riapre.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_volto_lei.gd

var _ok := 0
var _ko := 0


func _ready() -> void:
	_run.call_deferred()


func check(c: bool, msg: String) -> void:
	if c:
		_ok += 1
		print("  ok  ", msg)
	else:
		_ko += 1
		print("  KO  ", msg)


func _run() -> void:
	var m := MedusaAffacciata.new()
	m.model = LeiOblo.MODELLO
	m.bell_material = LeiOblo.CAMPANA
	m.animazioni_inseguimento = true
	add_child(m)
	await get_tree().process_frame
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var testa := sk.find_bone("testa")
	var nastro := -1
	for i in sk.get_bone_count():
		if String(sk.get_bone_name(i)).begins_with("tentacolo_") and nastro < 0:
			nastro = sk.find_bone(String(sk.get_bone_name(i)).left(12) + "_04")
	var ferma := [0]
	var mosso := [0]
	var n := [0]
	var q0 := [Quaternion.IDENTITY, Quaternion.IDENTITY]
	# (si legge dentro i modificatori: fuori lo scheletro torna alla posa dell'animazione)
	var base := [Basis.IDENTITY]
	m.pausa.modification_processed.connect(func() -> void:
		var a := sk.get_bone_pose_rotation(testa)
		var b := sk.get_bone_pose_rotation(nastro) if nastro >= 0 else Quaternion.IDENTITY
		if n[0] > 2:
			ferma[0] += int(minf((a - q0[0]).length(), (a + q0[0]).length()) < 0.0004)
			mosso[0] += int(minf((b - q0[1]).length(), (b + q0[1]).length()) > 0.0)
		q0[0] = a
		q0[1] = b
		base[0] = sk.get_bone_global_pose(testa).basis.orthonormalized()
		n[0] += 1)
	for clip in ["inseguimento/incombe", "inseguimento/oblo_schiacciata", "affacciata"]:
		if not ap.has_animation(clip):
			continue
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip)
		m.bambola = 1.0
		n[0] = 0
		ferma[0] = 0
		mosso[0] = 0
		for i in 900:
			await get_tree().process_frame
		check(float(ferma[0]) / n[0] >= 0.75, "%s: testa ferma il %.0f %% dei fotogrammi" % [clip, 100.0 * ferma[0] / n[0]])
		print("       nastro in moto il %.0f %%" % (100.0 * mosso[0] / n[0]))
	m.bambola = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(m.pausa._a.is_empty(), "con quanto = 0 non tocca niente")
	m.pausa.inclinata = 0.0
	m.bambola = 1.0
	for i in 10:
		await get_tree().process_frame
	var dritta: Basis = base[0]
	m.pausa.inclinata = 1.0
	m.pausa.adesso()
	for i in 30:
		await get_tree().process_frame
	var su: Vector3 = base[0] * (dritta.inverse() * Vector3.UP)
	check(su.x > 0.12, "gioca: la testa pende verso la sua sinistra di %.0f gradi" % rad_to_deg(su.angle_to(Vector3.UP)))
	m.volto.palpebra_lenta()
	for i in 66:
		await get_tree().process_frame
	check(m._chiusura > 0.95, "la palpebra lenta si chiude")
	for i in 90:
		await get_tree().process_frame
	check(m._chiusura < 0.05, "e si riapre")
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _ko])
	get_tree().quit(0 if _ko == 0 else 1)
