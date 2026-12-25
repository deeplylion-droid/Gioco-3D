class_name ParetePeluche
extends Node3D
## 239 ti guardano (tecnici_tessera.md, 9). Tre scaffali di agnellini di pezza tutti uguali: ogni volta che non li guardi
## girano la testa verso di te, mai mentre li vedi. Uno solo guarda da un'altra parte: quando passa il rosa, a lui gli occhi
## non si accendono. Quando ti avvicini e lo guardi, per un secondo non succede niente; poi respira, salta giù, e la tenda di
## peluche davanti al buco viene giù con lui. Il suo posto resta vuoto, e tiepido.
## Nessuna punizione: se gli spruzzi, salta prima. Se ti perdi, dopo un po' batte le zampe, svelto quando sei vicino.

signal trovato
signal aperta

const PELUCHE := "res://assets/tecnici/deposito/peluche.glb"
const PELO := "res://assets/models/bambini/agnello_calmo_agnello_calmo_colore.jpg"
const SHADER := preload("res://shaders/risalita/peluche.gdshader")
const F := DepositoPremi.PIANO
const RIGA := 0.52
const ALTO_RIPIANI := 0.04
## Gli scaffali: [verso (gradi), dove comincia, dove finisce, faccia del muro, colonne, righe]. Il primo lungo z, sul muro
## ovest; gli altri due lungo x, sul muro sud.
const SCAFFALI := [[90.0, 23.14, 30.18, -36.65, 21, 8], [180.0, -36.30, -34.06, 30.2, 7, 8], [180.0, -33.70, -32.42, 30.2, 4, 4]]
const FONDA := 0.30
## La tenda davanti al buco: colonne da..a (comprese) e righe sotto questa, del primo scaffale.
const TENDA := [6, 10, 4]
## Dove può stare quello vero: [colonna, riga] del primo scaffale.
const POSTI_VERO := [[2, 2], [13, 2], [16, 3], [4, 3], [18, 2]]
const GIRO_MAX := 1.35
const AIUTO := 40.0
const AIUTO_FORTE := 90.0

var risolta := false
var vero := 0
var _mm: MultiMesh
var _mat: ShaderMaterial
var _dati: Array[Dictionary] = []     # [dove, verso, tenda, giro, su]
var _tappo: StaticBody3D
var _assi: Array[MeshInstance3D] = []
var _tiepida: OmniLight3D
var _bersaglio: WaterHitbox
var _t := 0.0
var _guardato := 0.0
var _batte := 0.0
var _scatta := -1.0
var _stanza: DepositoPremi


func _ready() -> void:
	add_to_group(&"persist")
	_stanza = get_parent() as DepositoPremi
	vero = randi() % POSTI_VERO.size()
	_costruisci()


func _costruisci() -> void:
	var legno := Superfici.materiale("legno_panca", DepositoPremi.ZONA)
	var urti := StaticBody3D.new()
	urti.name = "Scaffali"
	add_child(urti)
	_tappo = StaticBody3D.new()
	_tappo.name = "Tenda"
	add_child(_tappo)
	for si in SCAFFALI.size():
		var s: Array = SCAFFALI[si]
		var lungo: float = s[2] - s[1]
		var passo: float = lungo / s[4]
		var alto: float = ALTO_RIPIANI + RIGA * s[5]
		var lungo_z: bool = si == 0
		for r in int(s[5]) + 1:
			var y := F + r * RIGA
			var tratti := [[s[1], s[2], false]]
			if si == 0 and r < TENDA[2]:
				# (i ripiani davanti al buco sono staccati: vengono giù con la tenda)
				tratti = [[s[1], s[1] + passo * TENDA[0], false], [s[1] + passo * TENDA[0], s[1] + passo * (TENDA[1] + 1), true], [s[1] + passo * (TENDA[1] + 1), s[2], false]]
			for t in tratti:
				var a := _asse(lungo_z, t[0], t[1], s[3], y, y + ALTO_RIPIANI, legno)
				if t[2]:
					_assi.append(a)
		# i montanti: ai due capi, uno ogni quattro colonne circa, e i due stipiti del buco
		var colonne := [0, s[4]]
		if si == 0:
			colonne = [0, 3, TENDA[0], TENDA[1] + 1, 15, 18, s[4]]
		for c: int in colonne:
			var x: float = clampf(s[1] + passo * c, s[1] + 0.0125, s[2] - 0.0125)
			_asse(lungo_z, x - 0.0125, x + 0.0125, s[3], F, F + alto, legno)
		if si == 0:
			for t in [[s[1], s[1] + passo * TENDA[0], F, F + alto, urti], [s[1] + passo * (TENDA[1] + 1), s[2], F, F + alto, urti],
					[s[1] + passo * TENDA[0], s[1] + passo * (TENDA[1] + 1), F + RIGA * TENDA[2], F + alto, urti],
					[s[1] + passo * TENDA[0], s[1] + passo * (TENDA[1] + 1), F, F + RIGA * TENDA[2], _tappo]]:
				_urto(t[4], Vector3(s[3] + FONDA * 0.5, (t[2] + t[3]) * 0.5, (t[0] + t[1]) * 0.5), Vector3(FONDA, t[3] - t[2], t[1] - t[0]))
		else:
			_urto(urti, Vector3((s[1] + s[2]) * 0.5, F + alto * 0.5, s[3] - FONDA * 0.5), Vector3(lungo, alto, FONDA))
		for c in int(s[4]):
			for r in int(s[5]):
				var q: float = s[1] + passo * (c + 0.5)
				var y := F + r * RIGA + ALTO_RIPIANI
				var dove := Vector3(s[3] + FONDA * 0.52, y, q) if lungo_z else Vector3(q, y, s[3] - FONDA * 0.52)
				_dati.append({"dove": dove, "verso": deg_to_rad(s[0]), "tenda": si == 0 and c >= TENDA[0] and c <= TENDA[1] and r < TENDA[2],
						"giro": 0.0, "su": 0.0, "scaffale": si, "c": c, "r": r})
	var g := (load(PELUCHE) as PackedScene).instantiate()
	var mesh := (g.find_child("PELUCHE_vicino", true, false) as MeshInstance3D).mesh
	g.free()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.resource_name = "peluche"
	_mat.set_shader_parameter(&"pelo", load(PELO))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = mesh
	_mm.instance_count = _dati.size()
	var posti: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 239
	for i in _dati.size():
		var d := _dati[i]
		d["caso"] = rng.randf()
		d["xf"] = Transform3D(Basis(Vector3.UP, d["verso"] + rng.randf_range(-0.05, 0.05)), d["dove"])
		posti.append(d["xf"])
		_mm.set_instance_transform(i, d["xf"])
		_scrivi(i)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Peluche"
	mi.multimesh = _mm
	mi.material_override = _mat
	mi.set_meta(&"trasformazioni", posti)
	add_child(mi)
	_tiepida = OmniLight3D.new()
	_tiepida.name = "Tiepida"
	_tiepida.light_color = DepositoPremi.CALDO
	_tiepida.omni_range = 0.7
	_tiepida.light_energy = 0.0
	_tiepida.visible = false
	_tiepida.set_meta(&"risveglio_ignora", true)
	add_child(_tiepida)
	_bersaglio = WaterHitbox.new()
	_bersaglio.name = "Vero"
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.34, 0.5, 0.34)
	f.shape = b
	_bersaglio.add_child(f)
	add_child(_bersaglio)
	_bersaglio.water_hit.connect(func(_l: float, _p: Vector3, _d: Vector3) -> void: _sveglia(0.25))
	_metti_il_vero()


func _asse(lungo_z: bool, a: float, b: float, muro: float, y0: float, y1: float, m: Material) -> MeshInstance3D:
	var lo := Vector3(muro, y0, a) if lungo_z else Vector3(a, y0, muro - FONDA)
	var hi := Vector3(muro + FONDA, y1, b) if lungo_z else Vector3(b, y1, muro)
	var mi := MeshInstance3D.new()
	mi.mesh = Superfici.scatola(hi - lo)
	mi.material_override = m
	mi.position = (lo + hi) * 0.5
	mi.name = "Asse_%d" % get_child_count()
	add_child(mi)
	return mi


func _urto(corpo: StaticBody3D, dove: Vector3, size: Vector3) -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	f.shape = b
	f.position = dove
	corpo.add_child(f)


func _indice_vero() -> int:
	for i in _dati.size():
		var d := _dati[i]
		if d["scaffale"] == 0 and d["c"] == POSTI_VERO[vero][0] and d["r"] == POSTI_VERO[vero][1]:
			return i
	return 0


func dove_vero() -> Vector3:
	return (_dati[_indice_vero()]["dove"] as Vector3) + Vector3.UP * 0.3


func _metti_il_vero() -> void:
	_bersaglio.position = dove_vero()
	_bersaglio.attivo = not risolta
	for i in _dati.size():
		_scrivi(i)


func _scrivi(i: int) -> void:
	var d := _dati[i]
	_mm.set_instance_custom_data(i, Color(d["giro"], d["su"], (2.0 if _batte > 0.0 else 0.0) if i == _indice_vero() and not risolta else 1.0, d.get("caso", 0.5)))


func _process(delta: float) -> void:
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not is_visible_in_tree():
		return
	var occhi := p.global_position + Vector3.UP * 1.5
	if occhi.y > -1.5 or occhi.x > -26.0:
		return
	if _stanza:
		_mat.set_shader_parameter(&"rosa_forza", 5.0 * _stanza.passa)
	var tanica := 0.0
	if p.water_pack and p.water_pack.is_spraying:
		tanica = 0.4
	_mat.set_shader_parameter(&"tanica_forza", tanica)
	_teste(occhi)
	if not risolta:
		_cerca(p, occhi, delta)


## Le teste girano solo fuori dall'inquadratura (con margine), un quarto della parete per fotogramma.
func _teste(occhi: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var avanti := -cam.global_basis.z
	var iv := -1 if risolta else _indice_vero()
	var chi := occhi if _guarda.is_zero_approx() else _guarda
	for i in range(Engine.get_process_frames() % 4, _dati.size(), 4):
		var d := _dati[i]
		if d.get("caduto", false):
			continue
		var v: Vector3 = (d["dove"] as Vector3) + Vector3.UP * 0.35 - cam.global_position
		if v.normalized().dot(avanti) > 0.42:
			continue
		var q := chi - (d["dove"] as Vector3) - Vector3.UP * 0.35
		var giro := clampf(wrapf(atan2(q.x, q.z) - float(d["verso"]), -PI, PI), -GIRO_MAX, GIRO_MAX)
		var su := clampf(-atan2(q.y, Vector2(q.x, q.z).length()), -0.5, 0.5)
		if i == iv:
			# (lui guarda dall'altra parte)
			giro = -signf(giro if absf(giro) > 0.01 else 1.0) * 1.15
			su = 0.1
		if absf(giro - float(d["giro"])) > 0.02 or absf(su - float(d["su"])) > 0.02:
			d["giro"] = giro
			d["su"] = su
			_scrivi(i)


## Un punto che guardano al posto tuo (lei, mentre conta); zero: guardano te.
var _guarda := Vector3.ZERO


func guardano(punto: Vector3) -> void:
	_guarda = punto


func _cerca(p: Player, occhi: Vector3, delta: float) -> void:
	if _scatta >= 0.0:
		_scatta -= delta
		_mat.set_shader_parameter(&"caldo", 0.5 * (0.5 + 0.5 * sin(_t * 5.0)))
		_t += delta
		if _scatta < 0.0:
			_salta()
		return
	if occhi.x > -30.8:
		return
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var v := dove_vero() - cam.global_position
	var piano := Vector2(v.x, v.z).length()
	if piano < 1.7 and v.normalized().dot(-cam.global_basis.z) > cos(deg_to_rad(12.0)):
		_guardato += delta
		if _guardato > 0.6:
			_sveglia(1.0)
	else:
		_guardato = maxf(0.0, _guardato - delta)
	if _t > AIUTO:
		_batte -= delta
		if _batte <= 0.0:
			_batte = clampf(piano * 0.34, 0.28, 1.9)
			Audio.suona(&"zoccoli_legno", dove_vero(), -5.0, 1.35)
	if _t > AIUTO_FORTE:
		_mat.set_shader_parameter(&"caldo", 0.10 + 0.10 * sin(_t * 2.2))


func _sveglia(fra: float) -> void:
	if risolta or _scatta >= 0.0:
		return
	_scatta = fra
	_t = 0.0
	_batte = maxf(_batte, 0.01)
	_scrivi(_indice_vero())
	trovato.emit()


## Giù dallo scaffale, tre balzi fino al buco, e la tenda cade.
func _salta() -> void:
	var i := _indice_vero()
	var da: Vector3 = _dati[i]["dove"]
	risolta = true
	_bersaglio.attivo = false
	_dati[i]["caduto"] = true
	_mat.set_shader_parameter(&"caldo", 0.0)
	Audio.suona(&"sonaglio", da, 2.0)
	var fuori := Vector3(-36.0, F, da.z)
	var buco := Vector3(-36.0, F, 26.0)
	var dentro := Vector3(-37.4, F, 26.0)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _posa(i, da.lerp(fuori, k) + Vector3.UP * (0.45 * 4.0 * k * (1.0 - k)), 0.0), 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void: Audio.suona(&"zoccoli_legno", fuori, 0.0))
	var corsa := maxf(0.25, fuori.distance_to(buco) / 4.2)
	tw.tween_method(func(k: float) -> void: _posa(i, fuori.lerp(buco, k) + Vector3.UP * absf(sin(k * corsa * 11.0)) * 0.16, 0.0 if buco.z > fuori.z else PI), 0.0, 1.0, corsa)
	tw.tween_callback(_cade_la_tenda)
	tw.tween_method(func(k: float) -> void: _posa(i, buco.lerp(dentro, k), -PI * 0.5), 0.0, 1.0, 0.3)
	tw.tween_callback(func() -> void: _mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -20, 0))))
	_tiepida.position = da + Vector3(0.0, 0.2, 0.0)
	_tiepida.visible = true
	_tiepida.light_energy = 0.9


func _posa(i: int, dove: Vector3, verso: float) -> void:
	_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, verso), dove))


## I peluche davanti al buco vengono giù a mucchio, ai due lati: in mezzo si passa.
func _cade_la_tenda() -> void:
	Audio.suona(&"peluche_piovono", Vector3(-36.4, F + 1.0, 26.0), 2.0)
	for f: CollisionShape3D in _tappo.find_children("*", "CollisionShape3D", false, false):
		f.set_deferred(&"disabled", true)
	var tw := create_tween().set_parallel()
	var k := 0
	for i in _dati.size():
		var d := _dati[i]
		if not d["tenda"] or d.get("caduto", false):
			continue
		d["caduto"] = true
		var da: Transform3D = d["xf"]
		var a := _posto_caduto(k)
		k += 1
		var ritardo := 0.05 * float(TENDA[2] - 1 - int(d["r"])) + float(d["caso"]) * 0.16
		tw.tween_method(func(q: float) -> void:
			var o := da.origin.lerp(a.origin, q)
			o.y = lerpf(da.origin.y, a.origin.y, q * q) + 0.25 * 4.0 * q * (1.0 - q) * float(d["caso"])
			_mm.set_instance_transform(i, Transform3D(Basis(da.basis.get_rotation_quaternion().slerp(a.basis.get_rotation_quaternion(), minf(1.0, q * 1.2))), o)),
			0.0, 1.0, 0.5 + 0.1 * float(d["r"])).set_delay(ritardo)
	for q in _assi.size():
		tw.tween_property(_assi[q], ^"position", _asse_giu(q)[0], 0.55).set_delay(0.08 * q).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(_assi[q], ^"rotation", _asse_giu(q)[1], 0.55).set_delay(0.08 * q)
	tw.chain().tween_callback(func() -> void: aperta.emit())


## Dove si ferma il k-esimo della tenda: sdraiato, a due file, a ridosso degli scaffali ai due lati del buco.
func _posto_caduto(k: int) -> Transform3D:
	var lato := 1.0 if k % 2 else -1.0
	var j := k / 2
	var fila := j % 3
	var piano := j / 6
	var z := 26.0 + lato * (1.18 + 0.30 * (j % 6 / 3) + 0.16 * piano)
	var x := -36.18 + 0.27 * fila + 0.06 * piano
	var b := Basis(Vector3.UP, PI * 0.5 + lato * 0.25 + 0.5 * sin(k * 2.4)) * Basis(Vector3.RIGHT, -PI * 0.5)
	return Transform3D(b, Vector3(x, F + 0.11 + 0.17 * piano, z))


## I quattro ripiani: per terra nel covo, uno sull'altro, contro il muro a sud del buco.
func _asse_giu(q: int) -> Array:
	return [Vector3(-37.15, F + 0.02 + ALTO_RIPIANI * q, 28.0 + 0.05 * q), Vector3(0, 0.04 * q, 0)]


## Come si trova dopo una ripartenza: già aperta.
func _gia_aperta() -> void:
	var i := _indice_vero()
	_dati[i]["caduto"] = true
	_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -20, 0)))
	_tiepida.position = (_dati[i]["dove"] as Vector3) + Vector3(0.0, 0.2, 0.0)
	_tiepida.visible = true
	_tiepida.light_energy = 0.9
	var k := 0
	for n in _dati.size():
		if _dati[n]["tenda"] and not _dati[n].get("caduto", false):
			_dati[n]["caduto"] = true
			_mm.set_instance_transform(n, _posto_caduto(k))
			k += 1
	for q in _assi.size():
		_assi[q].position = _asse_giu(q)[0]
		_assi[q].rotation = _asse_giu(q)[1]
	for f: CollisionShape3D in _tappo.find_children("*", "CollisionShape3D", false, false):
		f.disabled = true
	_bersaglio.attivo = false


func save_state() -> Dictionary:
	return {"risolta": risolta, "vero": vero}


func load_state(s: Dictionary) -> void:
	vero = clampi(int(s.get("vero", vero)), 0, POSTI_VERO.size() - 1)
	if bool(s.get("risolta", false)) and not risolta:
		risolta = true
		_metti_il_vero()
		_gia_aperta()
	else:
		_metti_il_vero()
