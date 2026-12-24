class_name OcchiRicambio
extends Node3D
## Sei occhi di ricambio in un portauova gigante, con la palpebra a peso delle bambole: la nave pende e si chiudono tutti
## insieme, pende di là e si riaprono. Uno è sempre in ritardo. Di spalle li senti: tic.

const RAGGIO := 0.135
@export var in_ritardo := 4
## Quello che nella stanza gemella non si chiude mai (-1: nessuno).
@export var non_si_chiude := -1
@export var muto := false
var _palpebre: Array[Node3D] = []
var _chiusi: PackedFloat32Array = [0, 0, 0, 0, 0, 0]
var _storia: PackedFloat32Array = []


func _ready() -> void:
	var p := PezziShow.new()
	var bianco := PezziShow.colore("occhio_vinile", Color(0.80, 0.74, 0.68), 0.12)
	bianco.clearcoat_enabled = true
	var iride := PezziShow.colore("occhio_iride", Color(0.72, 0.10, 0.34), 0.15)
	var nero := PezziShow.colore("occhio_pupilla", Color(0.01, 0.004, 0.008), 0.08)
	var cartone := PezziShow.colore("portauova", Color(0.30, 0.25, 0.20), 0.97)
	var pelle := PezziShow.colore("palpebra_vinile", Color(0.40, 0.42, 0.72), 0.28)
	pelle.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.box(Vector3(1.06, 0.05, 0.72), Vector3(0, 0.025, 0), cartone, &"")
	for i in 6:
		var c := Vector3((i % 3 - 1) * 0.34, 0.16, (i / 3 - 0.5) * 0.34)
		for k in 8:
			var a := TAU * k / 8.0
			p.box(Vector3(0.11, 0.10, 0.012), Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, 0.35), c + Vector3(cos(a) * 0.160, -0.095, sin(a) * 0.160)), cartone, &"")
		p.sfera(c, RAGGIO, bianco, Vector3.ONE, 28)
		var v := Vector3(0, 0.42, 1.0).normalized()
		p.sfera(c + v * RAGGIO * 0.46, RAGGIO * 0.60, iride, Vector3.ONE, 24)
		p.sfera(c + v * RAGGIO * 0.78, RAGGIO * 0.315, nero, Vector3.ONE, 20)
		var perno := Node3D.new()
		perno.position = c
		add_child(perno)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in 8:
			for x in 20:
				var q := []
				for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var th := PI * 0.5 * (y + d.y) / 8.0
					var fi := TAU * (x + d.x) / 20.0
					q.append(Vector3(sin(th) * cos(fi), cos(th), sin(th) * sin(fi)))
				for n: int in [0, 2, 1, 0, 3, 2]:
					st.set_normal(q[n])
					st.add_vertex(q[n] * RAGGIO * 1.045)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = pelle
		perno.add_child(m)
		_palpebre.append(perno)
	p.chiudi(self, "Occhi")


func _process(_d: float) -> void:
	_storia.append(Nave.gradi)
	if _storia.size() > 40:
		_storia.remove_at(0)
	for i in 6:
		var g := _storia[_storia.size() - 1] if i != in_ritardo else _storia[0]
		var voluto := smoothstep(0.35, 1.3, g)
		if i == non_si_chiude:
			voluto = 0.0
		var prima := _chiusi[i]
		_chiusi[i] = move_toward(prima, voluto, _d * 5.0)
		if not muto and prima < 0.96 and _chiusi[i] >= 0.96:
			SuoniShow.suona(self, "palpebra_tic", to_global(_palpebre[i].position), 0.0, 0.92 + 0.04 * i)
		# aperta: dietro la testa; chiusa: davanti
		_palpebre[i].rotation.x = lerpf(-0.95, 0.62, _chiusi[i])
