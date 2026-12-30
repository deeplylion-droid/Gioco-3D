class_name CampaneShow
extends Node3D
## Le cinque campane tubolari del proscenio: sol, si, do, re, mi (da sinistra per chi le guarda dal fondo del palco). Si
## suonano col getto. Quella di mezzo, il do, è la più grande, impolverata, con un cappellino di carta infilato sopra; dal
## suo gancio parte il cavo che va al fermo della botola. Lei canta due note e le indica: tu le suoni. L'ultima non la sa.

signal suonata(i: int)
## Una nota giusta: a che coppia siamo (1-3).
signal coppia_giusta(n: int)
signal sbagliata
signal ultima_nota(spettacolo_intero: bool)

const NOTE := ["sol", "si", "do", "re", "mi"]
const MIDI: Array[int] = [67, 71, 72, 74, 76]
const X: Array[float] = [4.0, 2.0, 0.0, -2.0, -4.0]
const LUNGHE: Array[float] = [1.30, 1.18, 1.75, 1.05, 0.95]
const Z := -14.3
## La cima delle campane: il getto dal fondo del palco passa sopra la testa di lei.
const CIMA := 4.55
const DO := 2
## Le tre coppie: mi re, re si, sol si. Poi il do.
const COPPIE := [[4, 3], [3, 1], [0, 1]]

var attive := false
var coppia := 0
var nota := 0
var finita := false
var _tubi: Array[Node3D] = []
var _dondola: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _pausa: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _presa: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _t := 0.0
var cappello: Node3D
var _cap_v := Vector3.ZERO
var _cap_vola := false
var hitbox: Array[WaterHitbox] = []


func _ready() -> void:
	var ottone := StandardMaterial3D.new()
	ottone.albedo_color = Color(0.86, 0.62, 0.25)
	ottone.metallic = 1.0
	ottone.roughness = 0.2
	var sporco := StandardMaterial3D.new()
	sporco.albedo_color = Color(0.42, 0.36, 0.28)
	sporco.metallic = 0.45
	sporco.roughness = 0.75
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.16, 0.16, 0.18)
	ferro.metallic = 0.7
	ferro.roughness = 0.55
	# la trave delle campane, appesa al boccascena con tre tiranti
	PezziVasca.box(self, Vector3(9.6, 0.10, 0.10), Vector3(0, CIMA + 0.35, Z), ferro, "Trave")
	for x: float in [-4.6, 1.0, 4.6]:
		PezziVasca.tra(self, Vector3(x, CIMA + 0.398, Z), Vector3(x, 8.05, Z), 0.018, ferro, "Tirante")
		PezziVasca.box(self, Vector3(0.10, 0.10, 0.46), Vector3(x, 8.05, Z + 0.19), ferro, "Staffa")
	for i in 5:
		var perno := Node3D.new()
		perno.name = "Campana_%s" % NOTE[i]
		perno.position = Vector3(X[i], CIMA + 0.30, Z)
		add_child(perno)
		var r := 0.085 if i == DO else 0.055
		var m := sporco if i == DO else ottone
		PezziVasca.cylinder(perno, 0.012, 0.32, Vector3(0, -0.15, 0), ferro, "Gancio")
		PezziVasca.cylinder(perno, r, LUNGHE[i], Vector3(0, -0.30 - LUNGHE[i] * 0.5, 0), m, "Tubo")
		PezziVasca.cylinder(perno, r * 1.25, 0.07, Vector3(0, -0.32, 0), m, "Testa")
		PezziVasca.cylinder(perno, r * 1.12, 0.04, Vector3(0, -0.28 - LUNGHE[i], 0), m, "Orlo")
		var h := WaterHitbox.new()
		h.name = "Bersaglio"
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.75, LUNGHE[i] + 0.35, 0.5)
		cs.shape = b
		h.add_child(cs)
		h.position = Vector3(0, -0.30 - LUNGHE[i] * 0.5, 0)
		perno.add_child(h)
		h.water_hit.connect(_colpo.bind(i))
		PezziVasca.unisci(perno, ["Tubo", "Testa", "Orlo"])
		hitbox.append(h)
		_tubi.append(perno)
	cappello = Node3D.new()
	cappello.name = "Cappellino"
	var cono := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.17
	cm.height = 0.34
	cm.cap_bottom = false
	cono.mesh = cm
	var carta := StandardMaterial3D.new()
	carta.albedo_color = Color(0.62, 0.36, 0.31)   # (sbiadita dalla polvere)
	carta.roughness = 0.95
	carta.cull_mode = BaseMaterial3D.CULL_DISABLED
	cono.material_override = carta
	cappello.add_child(cono)
	# la balena, appoggiata al cono dalla parte di chi suona
	var segno := Contrassegni.segno(&"balena", 0.05)
	var inclina := atan2(0.17, 0.34)
	segno.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -inclina)
	segno.position = Vector3(0, -0.055, -0.1125) + Vector3(0, sin(inclina), -cos(inclina)) * 0.004
	cappello.add_child(segno)
	cappello.position = Vector3(X[DO], CIMA + 0.40 + 0.17, Z)      # (in cima alla trave, sopra il do)
	add_child(cappello)
	# il cavo del do: sale alla trave, corre indietro sotto il soffitto e scende al fermo della botola
	var b := StrutturaShow.BOTOLA
	var punti := [Vector3(0, CIMA + 0.35, Z), Vector3(0, 7.6, Z), Vector3(b[1] + 0.15, 7.6, b[3] + 0.35), Vector3(b[1] + 0.15, 0.42, b[3] + 0.35)]
	for i in 3:
		_cavo(punti[i], punti[i + 1], ferro)
	for q: Vector3 in [punti[1], punti[2]]:
		var pu := PezziVasca.cylinder(self, 0.09, 0.05, q, ferro, "Puleggia")
		pu.rotation_degrees = Vector3(90, 0, 0)
		PezziVasca.box(self, Vector3(0.04, StrutturaShow.ALTO - q.y, 0.04), Vector3(q.x, (StrutturaShow.ALTO + q.y) * 0.5, q.z), ferro, "AstaPuleggia")
	PezziVasca.box(self, Vector3(0.16, 0.16, 0.16), punti[3] - Vector3(0, 0.04, 0), ferro, "FermoBotola")
	PezziVasca.unisci(self, ["Trave", "Tirante", "Staffa", "CavoDo", "Puleggia", "AstaPuleggia", "FermoBotola"])


func _cavo(a: Vector3, b: Vector3, m: Material) -> void:
	var c := PezziVasca.cylinder(self, 0.011, a.distance_to(b), (a + b) * 0.5, m, "CavoDo")
	var su := (b - a).normalized()
	var lato := su.cross(Vector3.FORWARD if absf(su.z) < 0.9 else Vector3.RIGHT).normalized()
	c.basis = Basis(lato, su, lato.cross(su))


## Quella che lei indica adesso (-1: non la sa).
func attesa() -> int:
	return COPPIE[coppia][nota] if coppia < COPPIE.size() else -1


func _colpo(litri: float, _p: Vector3, _d: Vector3, i: int) -> void:
	_presa[i] += litri
	_dondola[i] = minf(_dondola[i] + litri * 0.12, 0.25)
	if _presa[i] < 0.25 or _pausa[i] > 0.0:
		return
	_presa[i] = 0.0
	_pausa[i] = 0.9
	suona(i)


func suona(i: int) -> void:
	if finita:
		return
	# (il do alla fine del numero lo suona il copione «show_do», con il silenzio e lei che risponde)
	if not (i == DO and attive and coppia >= COPPIE.size()):
		Audio.suona(&"nota_campana", _tubi[i], 0.0, Audio.Spartito.tono(MIDI[i], 72))
	_dondola[i] = 0.25
	suonata.emit(i)
	if i == DO:
		if not _cap_vola:
			_cap_vola = true
			_cap_v = Vector3(0.6, 3.6, 1.9)
		if attive:
			finita = true
			ultima_nota.emit(coppia >= COPPIE.size())
		return
	if not attive:
		return
	if coppia >= COPPIE.size():
		sbagliata.emit()
	elif i == attesa():
		nota += 1
		if nota == 2:
			nota = 0
			coppia += 1
			coppia_giusta.emit(coppia)
	else:
		nota = 0
		sbagliata.emit()


func riparti() -> void:
	attive = false
	coppia = 0
	nota = 0
	finita = false


func _process(delta: float) -> void:
	_t += delta
	for i in 5:
		_pausa[i] = maxf(_pausa[i] - delta, 0.0)
		_presa[i] = maxf(_presa[i] - delta * 0.3, 0.0)
		_dondola[i] = lerpf(_dondola[i], 0.0, 1.0 - exp(-0.9 * delta))
		_tubi[i].rotation.x = sin(_t * 5.2 + i) * _dondola[i]
	if _cap_vola and cappello.position.y > ReteShow.PELO + 0.03:
		_cap_v.y -= 3.2 * delta
		_cap_v = _cap_v.lerp(Vector3(0.2, -1.1, 0.5), 1.0 - exp(-1.5 * delta))
		cappello.position += _cap_v * delta
		cappello.rotation += Vector3(2.1, 1.3, 1.7) * delta
