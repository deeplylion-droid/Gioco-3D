class_name ScaffaliPeluche
extends Node3D
## I premi piccoli della sala: scaffali fino al soffitto pieni di agnellini di pezza di mezzo metro, tinti di otto colori, un
## po' bagnati. Non sono la parete (quella è ParetePeluche, dove sta lui): qui sono tanti e basta, finché lei conta. Allora,
## una volta sola, quelli vicini a te girano la testa verso dove sei nascosto ([method tradisci]).

const PELUCHE := "res://assets/tecnici/deposito/peluche.glb"
const PELO := "res://assets/models/bambini/bambino_agnello_calmo_agnello_calmo_colore.jpg"      # (la stessa immagine del modello del bambino: quella di agnello_calmo.glb non si esporta)
const SHADER := preload("res://shaders/risalita/peluche.gdshader")
const RIGA := 0.52
const RIPIANO := 0.03
const FONDA := 0.28
## Ogni scaffale: [verso delle facce (gradi), da, a (lungo il muro), faccia del muro, colonne, righe, quota di partenza].
## A 0 e 180 gradi corre lungo x, a 90 e -90 lungo z.
@export var scaffali: Array = []

var _mm: MultiMesh
var _mat: ShaderMaterial
var _dati: Array[Dictionary] = []


func _ready() -> void:
	var legno := Superfici.materiale("legno_panca", DepositoPremi.ZONA)
	var urti := StaticBody3D.new()
	urti.name = "Urti"
	add_child(urti)
	var g := (load(PELUCHE) as PackedScene).instantiate()
	var mesh := (g.find_child("PELUCHE_vicino", true, false) as MeshInstance3D).mesh
	g.free()
	# (alleggerito, il modello non parte proprio da zero)
	var sotto := mesh.get_aabb().position.y
	var rng := RandomNumberGenerator.new()
	rng.seed = 239
	for s: Array in scaffali:
		var passo: float = (s[2] - s[1]) / s[4]
		var y0: float = s[6]
		var alto: float = RIPIANO + RIGA * s[5]
		var lungo_z: bool = absf(absf(s[0]) - 90.0) < 1.0
		var fuori := Basis(Vector3.UP, deg_to_rad(s[0])) * Vector3.BACK
		for r in int(s[5]) + 1:
			_asse(lungo_z, s[1], s[2], s[3], fuori, y0 + r * RIGA, y0 + r * RIGA + RIPIANO, legno)
		for c in range(0, int(s[4]) + 1, 4) + ([] if int(s[4]) % 4 == 0 else [int(s[4])]):
			var q: float = clampf(s[1] + passo * c, s[1] + 0.0125, s[2] - 0.0125)
			_asse(lungo_z, q - 0.0125, q + 0.0125, s[3], fuori, y0, y0 + alto, legno)
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(FONDA, alto, s[2] - s[1]) if lungo_z else Vector3(s[2] - s[1], alto, FONDA)
		f.shape = b
		f.position = _punto(lungo_z, (s[1] + s[2]) * 0.5, s[3], y0 + alto * 0.5) + fuori * FONDA * 0.5
		urti.add_child(f)
		for c in int(s[4]):
			for r in int(s[5]):
				if rng.randf() < 0.07:
					continue     # (qualche posto vuoto: li hanno vinti)
				var dove := _punto(lungo_z, s[1] + passo * (c + 0.5), s[3], y0 + r * RIGA + RIPIANO - sotto) + fuori * FONDA * 0.52
				_dati.append({"dove": dove, "verso": deg_to_rad(s[0]) + rng.randf_range(-0.16, 0.16), "giro": rng.randf_range(-0.12, 0.12), "caso": rng.randf()})
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.resource_name = "peluche_piccoli"
	_mat.set_shader_parameter(&"pelo", load(PELO))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = mesh
	_mm.instance_count = _dati.size()
	var posti: Array[Transform3D] = []
	for i in _dati.size():
		var d := _dati[i]
		var xf := Transform3D(Basis(Vector3.UP, d["verso"]), d["dove"])
		posti.append(xf)
		_mm.set_instance_transform(i, xf)
		_scrivi(i)
	var mi := MultiMeshInstance3D.new()
	# (l'ombra la fanno gli scaffali: questi sono 400 mila triangoli per ogni lampada, tutti insieme anche se se ne vede uno)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Peluche"
	mi.multimesh = _mm
	mi.material_override = _mat
	mi.set_meta(&"trasformazioni", posti)
	add_child(mi)
	# (le assi in una mesh sola per angolo di stanza)
	PezziVasca.unisci(self, ["Asse_"], 8.0)


func _punto(lungo_z: bool, q: float, muro: float, y: float) -> Vector3:
	return Vector3(muro, y, q) if lungo_z else Vector3(q, y, muro)


func _asse(lungo_z: bool, a: float, b: float, muro: float, fuori: Vector3, y0: float, y1: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var l := b - a
	mi.mesh = Superfici.scatola(Vector3(FONDA, y1 - y0, l) if lungo_z else Vector3(l, y1 - y0, FONDA))
	mi.material_override = m
	mi.position = _punto(lungo_z, (a + b) * 0.5, muro, (y0 + y1) * 0.5) + fuori * FONDA * 0.5
	mi.name = "Asse_%d" % get_child_count()
	add_child(mi)


func _scrivi(i: int) -> void:
	var d := _dati[i]
	_mm.set_instance_custom_data(i, Color(d["giro"], 0.0, 1.0, d["caso"]))


## Quanto rimandano gli occhi (il rosa di lei che passa).
func rosa(k: float) -> void:
	_mat.set_shader_parameter(&"rosa_forza", k)


## Quelli entro [param raggio] da [param dove] si voltano a guardarlo, piano. Torna quanti.
func tradisci(dove: Vector3, raggio := 3.2) -> int:
	var n := 0
	for i in _dati.size():
		var d := _dati[i]
		var v: Vector3 = dove - (d["dove"] as Vector3)
		if v.length() > raggio:
			continue
		n += 1
		var da: float = d["giro"]
		var a := clampf(wrapf(atan2(v.x, v.z) - float(d["verso"]), -PI, PI), -1.35, 1.35)
		var tw := create_tween()
		tw.tween_interval(randf_range(0.0, 0.5))
		tw.tween_method(func(k: float) -> void:
			d["giro"] = lerpf(da, a, k)
			_scrivi(i), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	return n
