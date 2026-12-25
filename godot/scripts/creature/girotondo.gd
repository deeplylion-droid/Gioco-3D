class_name Girotondo
extends Node3D
## Il girotondo del finale (visione «bambini e squalo», intervento 5): l'ultima immagine del capitolo. Sei bambini a semicerchio, per
## mano, aperto solo dalla parte del giocatore, fra il cubo e l'agnellino; in mezzo la lanterna; le loro ombre sono quelle vere,
## e sul soffitto, sopra di loro, c'è una settima ombra senza corpo che apre le braccia coi nastri giù, uno per ognuno.
##
## Il nodo sta dove sono i piedi del giocatore, che guarda verso -Z. Chi monta la scena (sala_sottomarino.gd, squadra tunnel) lo mette,
## muove la camera e chiama, in ordine:
##   [method accendi]          clic: la lanterna (prima si vede solo la griglia turchese del cubo)
##   [method porgi]            il cubo ti porge il foglio ([member foglio] si attacca a [method punto_foglio]); [method gesto_finito]
##   [method per_mano]         mentre la camera è sul foglio: si prendono per mano, e il cubo tiene il foglio nella mano libera
##   [method lei_apre]         mentre la camera risale: l'ombra di lei apre le braccia, l'agnellino tende lo zoccolo verso di te
##   [method spegni]           la lanterna si spegne; [signal la_mano] dice quando la manina bagnata prende la tua (al buio)
## Oppure [method scena_intera], che fa tutto a tempo (per i controlli). [method camera_finale] dice dove guardare alla fine.

signal la_mano

const CUBO := "res://scenes/creature/bambino_cubo.tscn"
const AGNELLO := "res://scenes/creature/bambino_agnello.tscn"
const CORO := "res://scenes/creature/bambino_coro_%s.tscn"
const SAGOMA := "res://assets/bambini_oggetti/sagoma_lei.json"
## Il raggio del cerchio e quanto sta davanti al giocatore il suo centro (m).
const RAGGIO := 1.12
const CENTRO := 1.80
## Quanto distano dal corpo, di lato, le mani in "per_mano" (m): da qui l'angolo fra un bambino e l'altro.
const MANO := 0.328
## La sagoma di lei: quanto sta sopra il bulbo (m), quanto è alta, e di quanto è spostata verso il fondo.
const OMBRA_SU := 0.18
const OMBRA_ALTA := 0.35
const OMBRA_INDIETRO := -0.016

## Le ombre vere e la settima ombra (falso: ognuno la sua, e niente di lei).
@export var ombre_vere := true
## La sagoma di lei sul soffitto. Spenta di serie: nel finale scritto da tunnel_finale.md l'ombra dalle tue spalle la fa la squadra tunnel.
@export var ombra_di_lei := false
@export var luce_energia := 7.0
@export var luce_portata := 7.5

var bambini: Array[Bambino] = []
var lanterna: LanternaCampeggio
var foglio: Node3D
var _lei: Node3D
var _braccia: Array[Node3D] = []
var _nastri: Array[MeshInstance3D] = []
var _apre := 0.0
var _t := 0.0


## Il posto [param i] nel cerchio (0 il cubo, a sinistra dell'apertura, 5 l'agnellino a destra): i piedi, girato verso il centro.
static func posto(i: int) -> Transform3D:
	var passo := 2.0 * atan(MANO / RAGGIO)
	# (angolo da -X, in senso orario visto dall'alto passando dal fondo)
	var a := (i - 2.5) * passo
	var c := Vector3(0, 0, -CENTRO)
	var p := c + Vector3(sin(a), 0, -cos(a)) * RAGGIO
	return Transform3D(Basis.looking_at(p - c, Vector3.UP), p)      # (la faccia, +Z, verso il centro)


func _ready() -> void:
	var scene: Array[String] = [CUBO, CORO % "rosso", CORO % "verde", CORO % "viola", CORO % "blu", AGNELLO]
	for i in scene.size():
		var b := (load(scene[i]) as PackedScene).instantiate() as Bambino
		b.name = "Bambino%d" % i
		b.modalita = Bambino.Modalita.OSSERVA
		b.reazione = Bambino.Reazione.NESSUNA
		b.distanza_fuga = 0.0
		b.gira_il_corpo = false
		b.inclina_ogni = 0.0
		b.fermo_vivo = true
		b.tiene_lontana = false
		b.transform = posto(i)
		add_child(b)
		b.ombra_vera = ombre_vere
		bambini.append(b)
	var f := bambini[5].get_node_or_null(^"Firma") as FirmaLuce
	if f:
		f.accesa = 0.0        # (niente rosa: la luce rosa vuol dire «lei è qui»)
	# il cubo ti aspetta col foglio basso fra le mani, girato verso di te
	bambini[0].transform = Transform3D(Basis.looking_at(posto(0).origin, Vector3.UP), posto(0).origin)
	bambini[0].porge([] as Array[Node3D])
	lanterna = LanternaCampeggio.new()
	lanterna.name = "Lanterna"
	lanterna.energia = luce_energia
	lanterna.portata = luce_portata
	add_child(lanterna)
	lanterna.position = Vector3(0, 0, -CENTRO)
	lanterna.rotation.y = 0.5
	lanterna.luce.shadow_blur = 1.1
	# (il ritaglio di lei sta a 18 cm dalla luce: col margine di serie l'ombra si bucava)
	lanterna.luce.shadow_bias = 0.014
	lanterna.luce.shadow_normal_bias = 0.5
	if ombra_di_lei:
		_crea_lei()


## Gli occhi del giocatore: tutti lo guardano.
func guarda(occhi: Vector3) -> void:
	for i in bambini.size():
		if i != 0 or bambini[0].modalita != Bambino.Modalita.PORGE:
			bambini[i].fissa(occhi)


func accendi() -> void:
	lanterna.accendi()


func porgi() -> void:
	bambini[0].porgi()


func gesto_finito() -> bool:
	var ap := bambini[0]._player_anim[0]
	return ap.current_animation == &"porge_tiene" or not ap.has_animation(&"porge_tiene")


func punto_foglio() -> Node3D:
	return bambini[0].punto_foglio()


## Si prendono per mano (con la camera sul foglio, o al buio). Il foglio resta al cubo, nella mano libera, che scende.
func per_mano(fusione := 0.9) -> void:
	var c := bambini[0]
	if foglio and is_instance_valid(foglio):
		var mano := _mano(c, "RightHand")
		if mano:
			foglio.reparent(mano, true)
	c.osserva()
	c.transform = posto(0)
	for i in bambini.size():
		bambini[i].gesto(&"per_mano", fusione if i == 0 else 0.5)
	# (tutti allo stesso istante: lo stesso passo, lo stesso respiro)


## L'ombra di lei apre le braccia in [param secondi] e l'agnellino tende lo zoccolo verso di te.
func lei_apre(secondi := 3.2) -> void:
	if _lei:
		_lei.visible = true
		var tw := create_tween()
		tw.tween_method(_apri_braccia, _apre, 1.0, secondi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(secondi * 0.45, false).timeout
	if is_inside_tree():
		bambini[5].gesto(&"tende_lo_zoccolo", 0.4)


## La lanterna si spegne; [param dopo] secondi dopo, al buio, la manina.
func spegni(dopo := 1.4) -> void:
	lanterna.spegni(0.25)
	var f := bambini[0].get_node_or_null(^"Firma") as FirmaLuce
	if f:
		f.spegni(0.6)
	await get_tree().create_timer(dopo, false).timeout
	if is_inside_tree():
		var a := get_node_or_null(^"/root/Audio")
		if a:
			a.call(&"suona", &"manina", to_global(Vector3(0.25, 0.9, -0.3)))
		la_mano.emit()


## Dove guarda la camera alla fine (nel mondo), partendo da [param occhi]: i bambini in basso, lei sopra.
func camera_finale(occhi: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(to_global(Vector3(0, 1.62, -4.2)) - occhi, Vector3.UP), occhi)


func scena_intera(occhi: Vector3) -> void:
	guarda(occhi)
	accendi()
	await get_tree().create_timer(1.0, false).timeout
	porgi()
	await get_tree().create_timer(2.0, false).timeout
	per_mano()
	guarda(occhi)
	await get_tree().create_timer(1.0, false).timeout
	await lei_apre()
	await get_tree().create_timer(2.4, false).timeout


## Quanto distano le mani dei vicini (m), dal [param i]-esimo al dopo: i test vogliono che si tocchino.
func distanza_mani(i: int) -> float:
	return _punta(bambini[i], "LeftHand").distance_to(_punta(bambini[i + 1], "RightHand"))


static func _punta(b: Bambino, osso: String) -> Vector3:
	var sk := b._piedi[0][1] as Skeleton3D
	var q := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(osso))
	# (il mezzo del palmo: 4 cm oltre il polso)
	return q.origin + q.basis.y.normalized() * 0.04


static func _mano(b: Bambino, osso: String) -> Node3D:
	var sk := b._piedi[0][1] as Skeleton3D if not b._piedi.is_empty() else null
	if sk == null:
		return null
	var att := BoneAttachment3D.new()
	att.bone_name = osso
	sk.add_child(att)
	att.force_update_transform()
	return att


# ---------------------------------------------------------------- la settima ombra
## Un ritaglio piatto della sua sagoma, orizzontale appena sopra la lanterna, che fa solo ombra: sul soffitto diventa grande quanto
## la stanza. Guardando verso il fondo è dritta: i piedi in fondo, la testa sopra i bambini.
func _crea_lei() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAGOMA))
	if not d is Dictionary:
		return
	_lei = Node3D.new()
	_lei.name = "OmbraDiLei"
	add_child(_lei)
	_lei.position = Vector3(0, lanterna.luce.position.y + OMBRA_SU, -CENTRO - OMBRA_INDIETRO)
	# nel piano: x di lato, y della sagoma (in su) verso il giocatore (+Z)
	var pt := func(q: Array) -> Vector2: return Vector2(float(q[0]), float(q[1]) - 1.0) * OMBRA_ALTA
	var poli := func(v: Array, perno: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		for q in v:
			out.append(pt.call(q) - perno)
		return out
	_lei.add_child(_ritaglio(poli.call(d["corpo"], Vector2.ZERO), d["buchi"].map(func(b): return poli.call(b, Vector2.ZERO))))
	for lato in ["sx", "dx"]:
		var perno: Vector2 = pt.call(d["spalla_" + lato])
		var n := Node3D.new()
		n.position = Vector3(perno.x, 0, perno.y)
		_lei.add_child(n)
		n.add_child(_ritaglio(poli.call(d["braccio_" + lato], perno), []))
		var mano := Marker3D.new()
		var m: Vector2 = (pt.call(d["mano_" + lato]) as Vector2) - perno
		mano.position = Vector3(m.x, 0, m.y)
		n.add_child(mano)
		_braccia.append(n)
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		mi.material_override = _nero()
		mi.extra_cull_margin = 1.0
		_lei.add_child(mi)
		_nastri.append(mi)
	_lei.visible = false
	_apri_braccia(0.0)


static func _nero() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _ritaglio(p: PackedVector2Array, buchi: Array) -> MeshInstance3D:
	var pezzi: Array = [p]
	for b: PackedVector2Array in buchi:
		# (un buco: si taglia il contorno in due con una riga che ci passa in mezzo, e si toglie da tutte e due le metà)
		var c := Vector2.ZERO
		for q in b:
			c += q / b.size()
		var nuovi: Array = []
		for metà: float in [-1.0, 1.0]:
			var r := PackedVector2Array([c + Vector2(0, -2), c + Vector2(metà * 2, -2), c + Vector2(metà * 2, 2), c + Vector2(0, 2)])
			for z: PackedVector2Array in pezzi:
				for y in Geometry2D.intersect_polygons(z, r):
					nuovi.append_array(Geometry2D.clip_polygons(y, b))
		pezzi = nuovi
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for z: PackedVector2Array in pezzi:
		for i in Geometry2D.triangulate_polygon(z):
			st.add_vertex(Vector3(z[i].x, 0, z[i].y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _nero()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.extra_cull_margin = 1.0
	return mi


func _apri_braccia(k: float) -> void:
	_apre = k
	if _braccia.size() < 2:
		return
	# dalle braccia lungo i fianchi alle braccia aperte, un poco in su
	_braccia[0].rotation.y = deg_to_rad(97.0) * k
	_braccia[1].rotation.y = deg_to_rad(-97.0) * k


func _process(delta: float) -> void:
	if _lei == null or not _lei.visible or not lanterna.luce.visible:
		return
	_t += delta
	for i in _nastri.size():
		_nastro(i)


## Un nastro: dalla mano (tre per parte) verso il bambino [param i], in linea con la lanterna: la sua ombra corre sul soffitto e scende
## sul muro fino alla sua. Ondeggia piano. Cresce mentre lei apre le braccia.
func _nastro(i: int) -> void:
	var im := _nastri[i].mesh as ImmediateMesh
	im.clear_surfaces()
	var k := smoothstep(0.35, 1.0, _apre)
	if k <= 0.01:
		return
	var mano := _braccia[0 if i < 3 else 1].get_child(1) as Marker3D
	var da := _lei.to_local(mano.global_position)
	# il punto sul raggio fra la lanterna e la testa del bambino, a pochi centimetri dalla luce: lì il nastro finisce sopra di lui
	var bulbo := _lei.to_local(lanterna.luce.global_position)
	var testa := _lei.to_local(bambini[i].global_position + Vector3.UP * 1.75)
	var a := bulbo + (testa - bulbo).normalized() * 0.30
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := 22
	for j in n + 1:
		var u := j / float(n) * k
		var p := da.lerp(a, u)
		var dir := (a - da).normalized()
		var lato := dir.cross(Vector3.UP).normalized()
		p += lato * sin(u * 9.0 - _t * 1.1 + i * 1.7) * 0.010 * u
		var w := 0.0050 * (1.0 - 0.55 * u)
		im.surface_add_vertex(p - lato * w)
		im.surface_add_vertex(p + lato * w)
	im.surface_end()
