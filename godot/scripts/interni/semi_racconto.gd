class_name SemiRacconto
extends Node3D
## I semi della storia negli interni (docs/visione/reparti/racconto.md, sezione 6, riga «interni»):
## - le targhette a cera sugli armadietti: sei ripassate di fresco, due raschiate, le altre sbiadite, e una nuova con un omino
##   arancione incollato sopra una coda di balena: bagnato, l'omino scivola giù;
## - i braccioli arancioni in cima alla rastrelliera: li vedi prendendo lo zaino, ti volti per uscire e non ci sono più;
## - la Polaroid 1 appoggiata alla lampada dei due grandi: si guarda e basta, non è fra le sedici da raccogliere.

signal seme(nome: StringName)

const ALTEZZA := 1.423           # m, il centro della targhetta
const SCIVOLA := 0.07
const LITRI := 0.5
## Dove va cosa: le sei fresche e la balena sulla fila est, davanti alla panca; le raschiate in fondo alla fila ovest.
const POSTI := {"armadietti_est_02": 0, "armadietti_est_03": 1, "armadietti_est_05": 2, "armadietti_est_06": 3, "armadietti_est_08": 4,
	"armadietti_est_10": 5, "armadietti_est2_00": 6, "armadietti_ovest_16": 7, "armadietti_ovest_17": 8}

## Il gancio libero della rastrelliera, fra lo zaino e il salvagente: il punto più alto del filo nel fondo della U (interni.gd).
const GANCIO := Vector3(14.725, 1.334, -8.68)
## Nel modello: il centro del buco del primo bracciolo e il suo raggio; l'asse del buco è la y.
const BUCO := Vector3(-0.064, 0.05, 0.040)
const BUCO_R := 0.029

var targhette := 0
var omino: Node3D
var braccioli: Node3D
var braccioli_spariti := false
var omino_giu := false
var _litri := 0.0
var _zaino_visto := false
var _r: Node3D
var _t := 0.0


func prepara(ambienti: Node3D) -> void:
	_r = ambienti
	braccioli = ambienti.find_child("braccioli_stanzino", true, false) as Node3D
	_appendi_braccioli()
	_targhette()
	_foto()
	add_to_group(&"persist")


# --- Targhette ---------------------------------------------------------------------------------

func _targhette() -> void:
	var ferme: Array[MeshInstance3D] = []
	var sbiadita: int = Contrassegni.TARGHETTE_SBIADITE[0]
	# l'anta che sbatte ha un nome suo
	for n in _r.find_children("armadietti_*", "MeshInstance3D", true, false) + _r.find_children("armadietto_sbatte_anta", "MeshInstance3D", true, false):
		var nome := String(n.name)
		if nome.ends_with("_corpo") or n.get_parent() is MeshInstance3D:
			continue       # il corpo vuoto non ha sportello
		var cella: int = POSTI.get(nome, -1)
		if cella < 0:
			cella = sbiadita
			sbiadita = mini(sbiadita + 1, int(Contrassegni.TARGHETTE_SBIADITE[1]))
		var m := n as MeshInstance3D
		var tag := Contrassegni.targhetta(cella)
		if not _attacca(m, tag):
			tag.free()
			continue
		targhette += 1
		if cella == Contrassegni.TARGHETTA_BALENA:
			_omino(tag)
		elif not nome.ends_with("_anta"):
			ferme.append(tag)
	if unisce:
		_unisci(ferme)


## Falso solo in test_targhette, che le misura una per una sul loro sportello.
static var unisce := true


## Quelle sugli sportelli chiusi non si muovono: una mesh sola, un disegno solo.
func _unisci(ferme: Array[MeshInstance3D]) -> void:
	if ferme.is_empty():
		return
	var st := SurfaceTool.new()
	for t in ferme:
		st.append_from(t.mesh, 0, global_transform.affine_inverse() * t.global_transform)
	var m := MeshInstance3D.new()
	m.name = "TarghetteChiuse"
	m.mesh = st.commit()
	m.material_override = ferme[0].get_active_material(0)
	m.cast_shadow = ferme[0].cast_shadow
	add_child(m)
	for t in ferme:
		t.free()


## Sul fronte dello sportello (+Z del modello), alla faccia vera della lamiera: raggi sui triangoli della mesh.
func _attacca(m: MeshInstance3D, tag: Node3D) -> bool:
	var tri := m.mesh.generate_triangle_mesh()
	if tri == null:
		return false
	var bb := m.get_aabb()
	var sc := m.global_basis.get_scale()
	var y := bb.position.y + ALTEZZA / sc.y
	var x := bb.get_center().x
	var z := -INF
	for u in [-0.03, 0.0, 0.03]:
		for v in [-0.03, 0.0, 0.03]:
			var h := tri.intersect_ray(Vector3(x + u / sc.x, y + v / sc.y, bb.end.z + 1.0), Vector3(0, 0, -1))
			if not h.is_empty():
				z = maxf(z, (h["position"] as Vector3).z)
	if z == -INF:
		return false
	m.add_child(tag)
	tag.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE / sc), Vector3(x, y, z + 0.0005 / sc.z))
	return true


func _omino(tag: Node3D) -> void:
	omino = Contrassegni.omino()
	tag.add_child(omino)
	omino.position = Vector3(-0.014, 0.0, 0.002)
	var w := WaterHitbox.new()
	w.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	w.name = "BagnaOmino"
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.34, 0.5, 0.12)
	cs.shape = b
	w.add_child(cs)
	add_child(w)
	w.global_transform = Transform3D(tag.global_basis.orthonormalized(), tag.global_position)
	w.water_hit.connect(func(q: float, _p: Vector3, _d: Vector3) -> void:
		_litri += q
		if _litri >= LITRI:
			scivola())


## La colla cede: l'omino scivola di sette centimetri, un po' storto, e sotto c'è la balena intera.
func scivola(subito := false) -> void:
	if omino_giu or omino == null:
		return
	omino_giu = true
	var a := omino.position + Vector3(-0.006, -SCIVOLA, 0)
	if subito:
		omino.position = a
		omino.rotation.z = 0.16
		return
	var t := create_tween().set_parallel(true)
	t.tween_property(omino, "position", a, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(omino, "rotation:z", 0.16, 2.4).set_trans(Tween.TRANS_SINE)
	seme.emit(&"balena")


# --- La foto -----------------------------------------------------------------------------------

func _foto() -> void:
	if _r.find_child("cabina_grandi", true, false) == null:
		return
	var f := (load("res://assets/models/polaroid/polaroid.glb") as PackedScene).instantiate() as Node3D
	f.name = "FotoComodino"
	add_child(f)
	var mi := f.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mi.set_surface_override_material(0, PolaroidPhoto._front_material(1))
	if mi.mesh.get_surface_count() > 1:
		mi.set_surface_override_material(1, PolaroidPhoto._back_material())
	# in piedi sul piede della lampada, la schiena contro lo stelo (2,63; 10,025), girata verso chi entra
	var verso := Vector3(-1.0, 0.0, 0.45).normalized()
	var a := deg_to_rad(15.0)
	var su := Vector3.UP * cos(a) - verso * sin(a)
	var n := verso * cos(a) + Vector3.UP * sin(a)
	var base := Vector3(2.63, 0.552, -10.025) + verso * 0.040
	f.global_transform = _r.global_transform * Transform3D(Basis(n.cross(su), n, su), base + su * 0.0535)


# --- I braccioli -------------------------------------------------------------------------------

## In cima alla rastrelliera li copriva il bordo: infilati sul gancio accanto allo zaino, li vedi per forza.
func _appendi_braccioli() -> void:
	if braccioli == null:
		return
	var su := Vector3(BUCO.x, 0.0, BUCO.z).normalized()      # il peso sta sotto il buco
	var l := Basis(su, Vector3.UP, su.cross(Vector3.UP))
	var w := Basis(Vector3.UP, Vector3.RIGHT, Vector3.UP.cross(Vector3.RIGHT))
	var b := w * l.transposed()
	braccioli.global_transform = _r.global_transform * Transform3D(b, GANCIO - b * (BUCO + su * BUCO_R))


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or braccioli_spariti or braccioli == null or GameState.player == null:
		return
	_t = 0.1
	var vede := Vista.vede(braccioli)
	var p := GameState.player
	if vede and _r.to_local(p.global_position).x > 11.0:
		_zaino_visto = true
	# li ha visti, ha la pompa in spalla, si è voltato
	if _zaino_visto and not vede and p.water_pack and p.water_pack.equipped:
		_togli_braccioli()
		seme.emit(&"braccioli")


func _togli_braccioli() -> void:
	braccioli_spariti = true
	braccioli.visible = false


func save_state() -> Dictionary:
	return {"braccioli": braccioli_spariti, "omino": omino_giu}


func load_state(d: Dictionary) -> void:
	if bool(d.get("braccioli", false)) and braccioli:
		_togli_braccioli()
	if bool(d.get("omino", false)):
		scivola(true)
