class_name OcchiRicambio
extends Node3D
## Sei occhi di ricambio in un portauova gigante, con la palpebra a peso delle bambole: la nave pende e si chiudono tutti
## insieme, pende di là e si riaprono. Uno è sempre in ritardo. Di spalle li senti: tic.
## Il bulbo è il suo: stesso materiale e stesso disegno, steso sulla palla come sul suo occhio.

const RAGGIO := 0.135
const SUO := "res://assets/models/medusa/medusa_occhio.tres"
## Il centro della pupilla nel suo disegno, e quanto disegno copre un raggio dell'occhio (misurati sulla mesh Medusa_Occhio: è proiettato di fronte).
const CENTRO := Vector2(0.51, 0.491)
const STESO := 0.7294
## Fin qui (nel disegno) c'è l'iride con le sue punte; più in là è tutto bianco, e il bianco si allunga fin dietro.
const BIANCO_DA := 0.47
@export var in_ritardo := 4
## Quello che nella stanza gemella non si chiude mai (-1: nessuno).
@export var non_si_chiude := -1
@export var muto := false
var _palpebre: Array[Node3D] = []
var _chiusi: PackedFloat32Array = [0, 0, 0, 0, 0, 0]
var _storia: PackedFloat32Array = []


func _ready() -> void:
	var p := PezziShow.new()
	var bulbi := SurfaceTool.new()
	bulbi.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cartone := PezziShow.colore("portauova", Color(0.30, 0.25, 0.20), 0.97)
	var pelle := PezziShow.colore("palpebra_vinile", Color(0.40, 0.42, 0.72), 0.28)
	pelle.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.box(Vector3(1.06, 0.05, 0.72), Vector3(0, 0.025, 0), cartone, &"")
	for i in 6:
		var c := Vector3((i % 3 - 1) * 0.34, 0.16, (i / 3 - 0.5) * 0.34)
		for k in 8:
			var a := TAU * k / 8.0
			p.box(Vector3(0.11, 0.10, 0.012), Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, 0.35), c + Vector3(cos(a) * 0.160, -0.095, sin(a) * 0.160)), cartone, &"")
		_bulbo(bulbi, c, Vector3(0, 0.42, 1.0).normalized())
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
	var b := MeshInstance3D.new()
	b.name = "Bulbi"
	b.mesh = bulbi.commit()
	b.material_override = _vinile()
	add_child(b)


## Il materiale del suo occhio, senza la luce che ha lei (sono pezzi di ricambio: al buio farebbero sei luci rosa) e più lucido, perché qui non
## c'è la cornea davanti.
static func _vinile() -> ShaderMaterial:
	var m := (load(SUO) as ShaderMaterial).duplicate() as ShaderMaterial
	m.resource_name = "occhio_vinile"
	m.set_shader_parameter(&"luce_propria", 0.0)
	m.set_shader_parameter(&"ruvidita", 0.14)
	return m


## Una palla in [param c] che guarda verso [param v]: gli anelli sono attorno allo sguardo, fitti davanti dove c'è il disegno.
static func _bulbo(st: SurfaceTool, c: Vector3, v: Vector3) -> void:
	const SPICCHI := 36
	const ANELLI := [0, 5, 10, 15, 20, 25, 30, 35, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 120, 130, 140, 150, 160, 170, 180]
	var destra := Vector3.UP.cross(v).normalized()
	var su := v.cross(destra)
	for i in ANELLI.size() - 1:
		for k in SPICCHI:
			var q := []
			for d: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var th := deg_to_rad(ANELLI[i + d.x])
				var fi := TAU * (k + d.y) / SPICCHI
				var lato := Vector2(cos(fi), sin(fi))
				var r := minf(sin(th) * STESO, BIANCO_DA) if th < PI * 0.5 else BIANCO_DA
				q.append([v * cos(th) + (destra * lato.x + su * lato.y) * sin(th), CENTRO + Vector2(lato.x, -lato.y) * r])
			for n: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[n][0])
				st.set_uv(q[n][1])
				st.add_vertex(c + (q[n][0] as Vector3) * RAGGIO)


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
