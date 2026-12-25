class_name PoseMani
extends RefCounted
## Le pose delle dita. Una posa sono 21 numeri in gradi, nell'ordine:
##   pollice: base, apertura, torsione, seconda, terza  (0-4)
##   indice, medio, anulare, mignolo: nocca, apertura, seconda, terza  (5-8, 9-12, 13-16, 17-20)
## Piegare è positivo; l'apertura è positiva verso il mignolo. A zero la mano è quella del modello: aperta, dita larghe.
## Le pose che toccano un oggetto si fanno con tools/blender/mani_presa.py, che chiude ogni falange finché tocca.

const NUMERI := 21

const POSE := {
	## mano molle, lungo il corpo
	&"riposo": [6, 4, 0, 12, 14, 14, 5, 22, 12, 20, 2, 28, 14, 25, -4, 32, 16, 28, -10, 32, 16],
	## abbandonata: di chi dormiva. Più aperta del riposo, le dita molli una diversa dall'altra
	&"abbandonata": [-2, -4, 0, 8, 8, 6, -3, 14, 7, 11, 0, 22, 10, 13, 2, 26, 12, 9, 5, 20, 9],
	## aperta, tesa: il palmo su un muro o su un vetro
	&"aperta": [0, 0, 0, 0, 4, -4, 0, 2, 0, -4, 0, 2, 0, -4, 0, 2, 0, -4, 2, 2, 0],
	## appoggiata: come aperta, ma le dita cedono
	&"appoggio": [2, 0, 0, 4, 8, 2, 2, 8, 3, 3, 1, 9, 3, 4, -2, 9, 3, 5, -5, 9, 3],
	## una difesa da niente: dita larghe e un po' chiuse
	&"difesa": [4, -6, 0, 8, 10, -8, -3, 24, 14, -4, 0, 26, 15, -2, 2, 27, 15, 0, 4, 28, 15],
	&"pugno": [30, 14, 10, 38, 42, 74, 12, 96, 52, 78, 4, 98, 52, 80, -7, 98, 52, 80, -18, 96, 52],
	## pollice e indice, le altre molli (foto, rotelle, tessere, nastro adesivo)
	&"pinza": [30, 16, 8, 14, 18, 44, 8, 40, 20, 40, 3, 46, 24, 40, -5, 48, 24, 38, -12, 46, 24],
	## tiene un foglio o una foto fra pollice e dita
	&"foglio": [26, 12, 6, 4, 10, 40, 7, 18, 8, 44, 3, 22, 10, 48, -5, 26, 12, 52, -12, 28, 12],
	## la foto fra il pollice (davanti) e le dita (dietro, quasi dritte)
	&"foto": [24, 18, 12, 6, 16, 2, 4, 6, 3, 3, 1, 8, 4, 6, -3, 14, 6, 10, -8, 20, 8],
	## attorno a una barra sottile (pioli, maniglie: circa 3-4 cm)
	&"barra": [34, 8, 12, 26, 34, 62, 9, 74, 40, 66, 3, 76, 40, 68, -5, 76, 40, 68, -14, 74, 40],
	## dita a uncino in una maniglia
	&"uncino": [10, 4, 0, 14, 16, 26, 9, 78, 46, 30, 3, 80, 46, 32, -5, 80, 46, 32, -14, 78, 46],
	## chi sta aspettando di toccare: si apre appena
	&"tesa": [2, -4, 0, 6, 10, 2, 0, 12, 7, 4, 0, 14, 8, 6, -1, 16, 9, 8, -4, 18, 10],
	## il pollice che sfrega il polso dell'altra mano
	&"sfrega": [22, 6, 6, 20, 22, 34, 8, 40, 22, 40, 3, 46, 24, 44, -5, 48, 26, 46, -13, 48, 26],
	&"indica": [28, 12, 8, 34, 38, 4, 6, 8, 4, 72, 4, 92, 50, 76, -6, 94, 50, 76, -16, 92, 50],
	## la destra sull'impugnatura della lancia (da mani_presa.py: PRESA_LANCIA qui sotto la corregge)
	&"lancia": [20, 0, 0, 20, 20, 30, 8, 40, 20, 30, 3, 40, 20, 30, -5, 40, 20, 30, -14, 40, 20],
}

const DATI := "res://assets/models/corpo/pose_oggetti.json"
static var _tutte: Dictionary = {}
static var _basi: Dictionary = {}


static func _carica() -> void:
	if not _tutte.is_empty():
		return
	for k in POSE:
		_tutte[k] = PackedFloat32Array(POSE[k])
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATI)) if FileAccess.file_exists(DATI) else null
	if j is Dictionary:
		for k in j:
			var d: Dictionary = j[k]
			_tutte[StringName(k)] = PackedFloat32Array(d["posa"])
			if d.has("base"):
				var b: Array = d["base"]
				var o: Array = d["origine"]
				# la matrice è scritta per righe
				_basi[StringName(k)] = Transform3D(Basis(Vector3(b[0][0], b[1][0], b[2][0]), Vector3(b[0][1], b[1][1], b[2][1]),
						Vector3(b[0][2], b[1][2], b[2][2])), Vector3(o[0], o[1], o[2]))


static func posa(nome: StringName) -> PackedFloat32Array:
	_carica()
	if not _tutte.has(nome):
		push_warning("PoseMani: posa sconosciuta «%s»" % nome)
		return _tutte[&"riposo"]
	return _tutte[nome]


static func esiste(nome: StringName) -> bool:
	_carica()
	return _tutte.has(nome)


## Dove sta il polso rispetto all'oggetto, per le pose calcolate su un oggetto vero.
static func base_oggetto(nome: StringName) -> Transform3D:
	_carica()
	return _basi.get(nome, Transform3D.IDENTITY)


static func fondi(a: PackedFloat32Array, b: PackedFloat32Array, t: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(NUMERI)
	for i in NUMERI:
		r[i] = lerpf(a[i], b[i], t)
	return r
