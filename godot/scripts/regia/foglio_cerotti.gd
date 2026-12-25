class_name FoglioCerotti
extends MeshInstance3D
## Sulla scrivania dell'infermeria, accanto alla scatola: il foglio di carta cerata con i cerotti dei bambini. Ne mancano quanti ne
## hai sul guanto, nello stesso ordine. Nessuno lo spiega.

const CARTA := "res://assets/regia/foglio_cerotti.png"
const MISURE := Vector2(0.128, 0.105)
const GRUPPO := &"foglio_cerotti"

var _strisce: MeshInstance3D
## Quanti ne restano sul foglio.
var restano := -1


func _init() -> void:
	name = "FoglioCerotti"
	var q := PlaneMesh.new()
	q.size = MISURE
	mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(CARTA)
	m.roughness = 0.55
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strisce = MeshInstance3D.new()
	_strisce.name = "Strisce"
	_strisce.material_override = Cerotti.materiale()
	_strisce.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_strisce)


func _ready() -> void:
	add_to_group(GRUPPO)
	aggiorna()


func aggiorna(presi := -1) -> void:
	var n := Cerotti.QUANTI - mini(Cerotti.quanti() if presi < 0 else presi, Cerotti.QUANTI)
	if n == restano:
		return
	restano = n
	if n == 0:
		_strisce.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var atlante := Vector2(1024, 1020)
	for i in range(Cerotti.QUANTI - n, Cerotti.QUANTI):
		var c := (Vector2(0.265 + 0.47 * (i % 2), 0.14 + 0.24 * (i / 2)) - Vector2(0.5, 0.5)) * MISURE
		var mezzo := Vector2(0.20, 0.0975) * MISURE
		var uv := Rect2(Vector2(i % 2, i / 2) * Cerotti.PEZZO / atlante, Cerotti.PEZZO / atlante)
		# (attaccati un po' storti, da mani piccole)
		var gira := sin(i * 7.3) * 0.05
		for k in [0, 1, 2, 0, 2, 3]:
			var a: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k]
			st.set_uv(uv.position + (a * 0.5 + Vector2(0.5, 0.5)) * uv.size)
			var p := c + (a * mezzo).rotated(gira)
			st.add_vertex(Vector3(p.x, 0.0006, p.y))
	_strisce.mesh = st.commit()
