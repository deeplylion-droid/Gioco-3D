class_name UscitaShow
extends Node3D
## Dalla galleria sott'acqua della vasca dello show alla strada di sempre: un pianerottolo, una scala di 18 gradini e un
## corridoio di servizio che sbuca nel muro ovest di C3, oltre la grata. Coordinate della sala. I muri, le lamiere e le
## lampade sono quelli della scala di servizio (RisalitaGioco). Alle spalle cala una saracinesca, e la vasca si toglie.
## Il vano nel muro di C3 si taglia nella mesh del raccordo quando arriva (come SerrandaMagazzino.togli_dal_raccordo): con
## RisalitaGioco.show_attivo spento il raccordo non si tocca.

const GIU := -3.2
const ALZATE := 18
const PEDATA := 0.28
const ALTO := 2.6
## La scala: x fra questi due, da questa z in giù verso sud.
const SX0 := -36.7
const SX1 := -35.2
const SZ0 := 5.6
const SZ1 := SZ0 + ALZATE * PEDATA
const Z_SARACINESCA := SZ1 + 1.4
## Il tratto verso est e il passaggio stretto fino a C3.
const EZ0 := 29.1
const EZ1 := 30.6
const EX1 := -21.0
const PZ0 := 30.5
const PZ1 := 31.42
const C3X := -16.0
const VANO_ALTO := 2.1
## La grata verde di C3, fra la porta della scala di servizio (z 37,95) e il magazzino.
const GRATA_Z := 36.9
## La grata di C2 nel modello del raccordo (tools/blender/ambienti2_raccordo.py): da lì si copia, coi suoi materiali.
const GRATA_C2_LARGA := 1.9

var chiusa := false
var cemento: Material
var lamiere: Material
var pavimento: Material
var pericolo: Material
var giallo: Material
var _corpo: StaticBody3D
var _anta: AnimatableBody3D
var _vasca: Node3D      ## (VascaShow: vedi ZonaVasca.vasca)
var _guardia: OmniLight3D      ## (la lampada blu sulla parete destra della vasca, ParetePalco)
var _raccordo_fatto := false


func costruisci() -> void:
	_corpo = StaticBody3D.new()
	_corpo.name = "Corpo"
	_corpo.collision_layer = Layers.WORLD
	_corpo.collision_mask = 0
	add_child(_corpo)
	_giu()
	_scala()
	_sopra()
	_saracinesca()
	_lampade()
	PezziVasca.unisci(self, ["Pavimento", "Soffitto", "Zoccolo", "Lamiere", "Gradino", "Bordo", "Guida", "Muro"], 10.0, "MuriUscita")
	if chiusa:
		_metti_anta(0.0)


# --- Pezzi ------------------------------------------------------------------------------------------------------------

func _box(a: Vector3, b: Vector3, m: Material, solido := true, nome := "Muro") -> MeshInstance3D:
	var lo := a.min(b)
	var hi := a.max(b)
	if solido:
		Graybox.box_shape(_corpo, hi - lo, (lo + hi) * 0.5)
	return PezziVasca.box(self, hi - lo, (lo + hi) * 0.5, m, nome)


## Un muro da [param a] a [param b], zoccolo di cemento alto 1 m sopra [param base] e lamiere sopra.
func _muro(a: Vector3, b: Vector3, base: float) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	var z := clampf(base + 1.0, lo.y, hi.y)
	if z > lo.y + 0.01:
		_box(lo, Vector3(hi.x, z, hi.z), cemento, true, "Zoccolo")
	if hi.y > z + 0.01:
		_box(Vector3(lo.x, z, lo.z), hi, lamiere, true, "Lamiere")


## Il pianerottolo in fondo alla galleria (x −38,4…−36, soffitto a −0,95) allargato verso est fino alla scala.
func _giu() -> void:
	var x0 := -38.4
	_box(Vector3(x0, GIU - 0.3, 4.0), Vector3(SX1, GIU, SZ0), pavimento, true, "Pavimento")
	_box(Vector3(x0 - 0.2, -0.95, 4.0), Vector3(SX1 + 0.2, -0.70, SZ0), cemento, true, "Soffitto")
	_muro(Vector3(x0 - 0.2, GIU, 4.0), Vector3(x0, -0.95, SZ0), GIU)
	_muro(Vector3(x0 - 0.2, GIU, SZ0), Vector3(SX0, -0.70, SZ0 + 0.2), GIU)
	# (quattro millimetri davanti alla testa del muro della galleria, larga trenta centimetri: sullo stesso piano sfarfallavano)
	_muro(Vector3(-36.0, GIU, 3.8), Vector3(SX1 + 0.2, -0.95, 4.004), GIU)
	_muro(Vector3(SX1, GIU, 4.0), Vector3(SX1 + 0.2, -0.95, SZ0), GIU)


func _scala() -> void:
	var a := -GIU / ALZATE
	for i in ALZATE:
		var z := SZ0 + i * PEDATA
		_box(Vector3(SX0, GIU + a * i - 0.25, z), Vector3(SX1, GIU + a * (i + 1), z + PEDATA), pavimento, false, "Gradino")
		_box(Vector3(SX0, GIU + a * (i + 1) - 0.034, z - 0.004), Vector3(SX1, GIU + a * (i + 1) + 0.001, z + 0.055), pericolo, false, "Bordo")
	var lungo := ALZATE * PEDATA
	var ang := atan2(-GIU, lungo)
	var l := sqrt(lungo * lungo + GIU * GIU)
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(SX1 - SX0, 0.1, l)
	f.shape = s
	f.transform = Transform3D(Basis(Vector3.RIGHT, -ang), Vector3((SX0 + SX1) * 0.5, GIU * 0.5 - 0.05 / cos(ang), SZ0 + lungo * 0.5))
	_corpo.add_child(f)
	# i fianchi, e il soffitto: sale coi gradini dal pianerottolo al corridoio di sopra
	for x: float in [SX0 - 0.2, SX1]:
		_muro(Vector3(x, GIU - 0.3, SZ0 + (0.2 if x < SX0 else 0.0)), Vector3(x + 0.2, ALTO, SZ1), GIU)
	# sopra il pianerottolo: l'architrave, largo fin dietro i due fianchi, e a ovest il pezzo fra il suo muro e il fianco (restava una fessura di
	# venti centimetri, e di là si vedeva il retro della vasca)
	_muro(Vector3(SX0 - 0.2, -0.70, SZ0 - 0.2), Vector3(SX1 + 0.2, ALTO, SZ0), -0.95)
	_muro(Vector3(SX0 - 0.2, -0.70, SZ0), Vector3(SX0, ALTO, SZ0 + 0.2), GIU)
	_box(Vector3(SX0 - 0.2, ALTO, SZ0 - 0.2), Vector3(SX1 + 0.2, ALTO + 0.2, SZ1), cemento, true, "Soffitto")
	# il corrimano giallo sul fianco est, con le staffe al muro
	var ra := Vector3(SX1 - 0.07, GIU + a + 0.95, SZ0 + 0.1)
	var rb := Vector3(SX1 - 0.07, 0.95, SZ1 - PEDATA + 0.1)
	var c := Node3D.new()
	c.name = "Corrimano"
	add_child(c)
	PezziVasca.tra(c, ra, rb, 0.025, giallo, "Tubo")
	for k in 3:
		var pk := ra.lerp(rb, (k + 0.5) / 3.0)
		PezziVasca.box(c, Vector3(0.07, 0.03, 0.03), pk + Vector3(0.035, 0, 0), giallo, "Staffa%d" % k)


func _sopra() -> void:
	# verso sud
	_box(Vector3(SX0, -0.2, SZ1), Vector3(SX1, 0.0, EZ1), pavimento, true, "Pavimento")
	_box(Vector3(SX0 - 0.2, ALTO, SZ1), Vector3(SX1 + 0.2, ALTO + 0.2, EZ1 + 0.2), cemento, true, "Soffitto")
	_muro(Vector3(SX0 - 0.2, 0.0, SZ1), Vector3(SX0, ALTO, EZ1 + 0.2), 0.0)
	_muro(Vector3(SX1, 0.0, SZ1), Vector3(SX1 + 0.2, ALTO, EZ0), 0.0)
	_muro(Vector3(SX0, 0.0, EZ1), Vector3(EX1 - 1.5, ALTO, EZ1 + 0.2), 0.0)
	# verso est
	_box(Vector3(SX1, -0.2, EZ0), Vector3(EX1, 0.0, EZ1), pavimento, true, "Pavimento")
	_box(Vector3(SX1 + 0.2, ALTO, EZ0 - 0.2), Vector3(EX1 + 0.2, ALTO + 0.2, EZ1 + 0.2), cemento, true, "Soffitto")
	_muro(Vector3(SX1 + 0.2, 0.0, EZ0 - 0.2), Vector3(EX1 + 0.2, ALTO, EZ0), 0.0)
	# il gomito e il passaggio stretto: fra il muro del magazzino e la vasca dell'oblò c'è un metro
	_box(Vector3(EX1 - 1.5, -0.2, EZ1), Vector3(EX1, 0.0, PZ1), pavimento, true, "Pavimento")
	_box(Vector3(EX1 - 1.7, ALTO, EZ1 + 0.2), Vector3(EX1, ALTO + 0.2, PZ1 + 0.15), cemento, true, "Soffitto")
	_muro(Vector3(EX1 - 1.7, 0.0, EZ1 + 0.2), Vector3(EX1 - 1.5, ALTO, PZ1 + 0.15), 0.0)
	_muro(Vector3(EX1, 0.0, EZ0), Vector3(EX1 + 0.2, ALTO, PZ0), 0.0)
	_box(Vector3(EX1, -0.2, PZ0), Vector3(C3X - 0.3, 0.0, PZ1), pavimento, true, "Pavimento")
	_box(Vector3(EX1, ALTO, PZ0 - 0.15), Vector3(C3X - 0.3, ALTO + 0.2, PZ1 + 0.15), cemento, true, "Soffitto")
	_muro(Vector3(EX1 - 1.5, 0.0, PZ1), Vector3(C3X - 0.3, ALTO, PZ1 + 0.15), 0.0)
	_muro(Vector3(EX1 + 0.2, 0.0, PZ0 - 0.15), Vector3(-18.0, ALTO, PZ0), 0.0)


func _saracinesca() -> void:
	_anta = AnimatableBody3D.new()
	_anta.name = "Saracinesca"
	_anta.collision_layer = Layers.WORLD
	_anta.collision_mask = 0
	_anta.sync_to_physics = false
	add_child(_anta)
	var larga := SX1 - SX0
	Graybox.box_shape(_anta, Vector3(larga, ALTO, 0.05), Vector3(0, ALTO * 0.5, 0))
	for k in 20:
		PezziVasca.box(_anta, Vector3(larga - 0.02, ALTO / 20.0 - 0.012, 0.03), Vector3(0, (k + 0.5) * ALTO / 20.0, 0), lamiere, "Doga")
	PezziVasca.box(_anta, Vector3(larga - 0.02, 0.05, 0.05), Vector3(0, 0.025, 0), giallo, "Barra")
	# le guide ai lati e il cassone in alto, dove sta arrotolata
	for x: float in [SX0 + 0.02, SX1 - 0.02]:
		_box(Vector3(x - 0.02, 0.0, Z_SARACINESCA - 0.045), Vector3(x + 0.02, ALTO, Z_SARACINESCA + 0.045), giallo, false, "Guida")
	_box(Vector3(SX0, ALTO - 0.32, Z_SARACINESCA - 0.16), Vector3(SX1, ALTO, Z_SARACINESCA + 0.16), lamiere, true, "Cassone")
	_metti_anta(1.0)


## 1 = su (arrotolata nel cassone), 0 = giù.
func _metti_anta(k: float) -> void:
	_anta.position = Vector3((SX0 + SX1) * 0.5, k * (ALTO - 0.30), Z_SARACINESCA)
	# (quello che è arrivato al cassone è arrotolato: non si disegna dentro la lamiera)
	for n in _anta.get_children():
		if n is MeshInstance3D:
			(n as MeshInstance3D).visible = n.position.y + _anta.position.y < ALTO - 0.33
	(_anta.get_child(0) as CollisionShape3D).disabled = k > 0.9


func chiudi(subito: bool) -> void:
	if chiusa:
		return
	chiusa = true
	if _anta == null:
		return   # (la costruzione la mette già giù)
	if subito:
		_metti_anta(0.0)
		return
	Audio.suona(&"cancello_ruota", _anta.global_position + Vector3.UP * 2.0, 0.0, 0.8)
	var tw := create_tween()
	tw.tween_method(_metti_anta, 1.0, 0.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): Audio.suona(&"saracinesca_fine", _anta.global_position, 2.0, 0.9))


func _lampade() -> void:
	# [punto sulla faccia del muro, verso]: in cima alla scala, all'angolo, a metà del tratto verso est e sul vano di C3
	for q: Array in [[Vector3(SX0, 1.95, SZ1 - 1.6), Vector3.RIGHT], [Vector3(SX0, 1.95, 21.0), Vector3.RIGHT], [Vector3(SX0, 1.95, 29.9), Vector3.RIGHT],
			[Vector3(-28.4, 1.95, EZ0), Vector3.BACK], [Vector3(EX1, 1.95, 29.8), Vector3.LEFT]]:
		var verso: Vector3 = q[1] + Vector3(0, -0.5, 0)
		var l := LampadaMuro.monta(self, q[0], verso)
		var o := OmniLight3D.new()
		o.position = l.position + verso.normalized() * 0.3
		o.light_color = Color(1.0, 0.18, 0.12)
		o.light_energy = 1.8
		o.omni_range = 7.0
		o.omni_attenuation = 1.3
		o.distance_fade_enabled = true
		o.distance_fade_begin = 22.0
		o.distance_fade_length = 6.0
		o.set_meta(&"risveglio_ignora", true)
		add_child(o)


# --- Il giocatore ------------------------------------------------------------------------------------------------------

func collega(v: Node3D) -> void:
	_vasca = v


func _physics_process(_delta: float) -> void:
	if not _raccordo_fatto:
		_cerca_raccordo()
	var p := GameState.player
	if chiusa or p == null or not is_instance_valid(p) or GameState.is_dying or _vasca == null or not is_instance_valid(_vasca):
		return
	var q := p.global_position
	# (non fa ombra, e da dietro il muro tingeva di blu il fianco della scala: chi è nella galleria o qui la vasca da sopra non la vede, e si spegne)
	var qui := q.x > -37.0 or (q.x > -38.5 and q.y < -1.0)
	if qui and not is_instance_valid(_guardia):
		_guardia = _vasca.find_child("LuceGuardia", true, false) as OmniLight3D
	if is_instance_valid(_guardia):
		_guardia.visible = not qui
	if q.x > SX0 - 0.1 and q.x < SX1 + 0.1 and q.y > -0.3 and q.y < 1.5 and q.z > Z_SARACINESCA + 1.6 and q.z < Z_SARACINESCA + 8.0:
		GameState.capture_snapshot("show_uscita", ZonaVasca.ORDINI[&"palco"],
				Transform3D(Basis(Vector3.UP, PI), Vector3((SX0 + SX1) * 0.5, 0.05, Z_SARACINESCA + 2.4)))
		var v := _vasca
		_vasca = null
		v.esci()


# --- C3 ----------------------------------------------------------------------------------------------------------------

func _cerca_raccordo() -> void:
	var t := get_tree().current_scene.get_node_or_null(^"Tecnici") if get_tree().current_scene else null
	if t == null or t.get(&"raccordo_richiesta") == null:
		return
	var rr := t.get(&"raccordo_richiesta") as RaccordoARichiesta
	if rr.raccordo == null or rr.lavori_in_corso() or not AttesaZone.e_pronta(&"raccordo"):
		return
	_raccordo_fatto = true
	prepara_c3(rr.raccordo)


## Il vano nel muro ovest di C3 e la grata verde, sul raccordo [param r] appena arrivato.
func prepara_c3(r: Node3D) -> void:
	var dettagli := r.get_node_or_null(^"RACCORDO_dettagli") as MeshInstance3D
	var struttura := r.get_node_or_null(^"RACCORDO_struttura") as MeshInstance3D
	if dettagli == null or struttura == null:
		push_warning("UscitaShow: il raccordo non ha più i nodi di prima, C3 resta com'è")
		return
	_grata(dettagli)
	var vano := AABB(Vector3(-16.4, 0.001, PZ0 - 0.001), Vector3(0.7, VANO_ALTO, 0.97))
	struttura.mesh = togli(struttura.mesh as ArrayMesh, struttura.global_transform.affine_inverse() * vano)
	dettagli.mesh = togli(dettagli.mesh as ArrayMesh, dettagli.global_transform.affine_inverse() * vano)
	# le forme del muro: via le due vecchie, al loro posto il muro col vano
	for n in ["c3_muro_o_basso_col", "c3_muro_o_alto_col"]:
		var c := r.get_node_or_null(n) as CollisionObject3D
		if c:
			c.collision_layer = 0
	Graybox.box_shape(_corpo, Vector3(0.3, 2.8, 37.95 - vano.end.z), Vector3(-16.15, 1.4, (37.95 + vano.end.z) * 0.5))
	Graybox.box_shape(_corpo, Vector3(0.3, 2.8 - VANO_ALTO, vano.size.z), Vector3(-16.15, (2.8 + VANO_ALTO) * 0.5, vano.get_center().z))
	# il telaio d'acciaio chiude lo spessore del muro
	var verde := _materiale_di(dettagli, "verde")
	_box(Vector3(-16.34, 0.0, vano.end.z - 0.06), Vector3(-15.96, VANO_ALTO, vano.end.z + 0.004), verde, true, "Stipite")
	_box(Vector3(-16.34, 0.0, PZ0 - 0.004), Vector3(-15.96, VANO_ALTO, PZ0 + 0.04), verde, true, "Stipite")
	_box(Vector3(-16.34, VANO_ALTO - 0.06, PZ0), Vector3(-15.96, VANO_ALTO + 0.004, vano.end.z), verde, true, "Architrave")


func _materiale_di(mi: MeshInstance3D, nome: String) -> Material:
	for s in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s)
		if (m and nome in m.resource_name) or nome in String((mi.mesh as ArrayMesh).surface_get_name(s)):
			return m
	return giallo


## La grata di C2 copiata di traverso in C3: sbarre, traversi, catena e lucchetto.
func _grata(dettagli: MeshInstance3D) -> void:
	var inv := dettagli.global_transform
	var am := dettagli.mesh as ArrayMesh
	var z_c := 0.0
	var nuova := ArrayMesh.new()
	var box := AABB(Vector3(GRATA_C2_X - 0.22, -0.02, 44.9), Vector3(0.44, 2.9, 2.02))
	for s in am.get_surface_count():
		var arr := am.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var quanti := 0
		for t in range(0, idx.size(), 3):
			var q := [inv * v[idx[t]], inv * v[idx[t + 1]], inv * v[idx[t + 2]]]
			if not (box.has_point(q[0]) and box.has_point(q[1]) and box.has_point(q[2])):
				continue
			quanti += 1
			for k in 3:
				var w: Vector3 = q[k]
				var n := (inv.basis * nn[idx[t + k]]).normalized()
				# da z (di traverso a C2) a x (di traverso a C3): un quarto di giro
				st.set_normal(Vector3(-n.z, n.y, n.x))
				if not uv.is_empty():
					st.set_uv(uv[idx[t + k]])
				st.add_vertex(Vector3(-15.0 - (w.z - 45.91) * 2.0 / GRATA_C2_LARGA, w.y, GRATA_Z + (w.x - GRATA_C2_X)))
		if quanti > 0:
			st.generate_tangents()
			st.commit(nuova)
			nuova.surface_set_material(nuova.get_surface_count() - 1, dettagli.get_active_material(s))
			z_c += quanti
	var mi := MeshInstance3D.new()
	mi.name = "GrataC3"
	mi.mesh = nuova
	mi.set_meta(&"triangoli", z_c)
	add_child(mi)
	Graybox.box_shape(_corpo, Vector3(2.0, 2.8, 0.06), Vector3(-15.0, 1.4, GRATA_Z))


## Dove sta la grata di C2 (x nel mondo).
const GRATA_C2_X := -5.925


## La mesh senza quello che sta dentro [param b]: i triangoli a cavallo si tagliano sul bordo, non si perdono.
static func togli(src: ArrayMesh, b: AABB) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var resta := PackedInt32Array()
		var tagliati: Array[PackedInt32Array] = []
		for t in range(0, idx.size(), 3):
			var tb := AABB(v[idx[t]], Vector3.ZERO).expand(v[idx[t + 1]]).expand(v[idx[t + 2]])
			if tb.grow(0.0001).intersects(b):
				tagliati.append(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
			else:
				resta.append_array([idx[t], idx[t + 1], idx[t + 2]])
		for t in tagliati:
			_taglia(arr, t, b, resta)
		arr[Mesh.ARRAY_INDEX] = resta
		if resta.is_empty():
			arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 0, 0])
		# (gli spigoli della pelle stanno in CUSTOM0 a virgola mobile: senza dirlo la superficie viene rifiutata)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
				src.surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	return out


## Toglie dal triangolo [param t] la parte dentro la scatola: a ogni faccia la parte fuori si tiene, quella dentro continua.
static func _taglia(arr: Array, t: PackedInt32Array, b: AABB, resta: PackedInt32Array) -> void:
	var dentro := Array(t)
	for asse in 3:
		for lato in 2:
			var quota: float = b.position[asse] if lato == 0 else b.end[asse]
			var segno := 1.0 if lato == 0 else -1.0
			var fuori := []
			var nuovo := []
			for i in dentro.size():
				var a: int = dentro[i]
				var c: int = dentro[(i + 1) % dentro.size()]
				var da: float = ((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)[a][asse] - quota) * segno
				var dc: float = ((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)[c][asse] - quota) * segno
				if da >= 0.0:
					nuovo.append(a)
				if da <= 0.0:
					fuori.append(a)
				if (da > 0.0 and dc < 0.0) or (da < 0.0 and dc > 0.0):
					var m := _in_mezzo(arr, a, c, da / (da - dc))
					nuovo.append(m)
					fuori.append(m)
			_ventaglio(fuori, resta)
			dentro = nuovo
			if dentro.size() < 3:
				return


static func _ventaglio(q: Array, resta: PackedInt32Array) -> void:
	for i in range(1, q.size() - 1):
		resta.append_array([q[0], q[i], q[i + 1]])


## Un vertice nuovo fra [param a] e [param c], con tutti i suoi dati; ritorna il suo numero.
static func _in_mezzo(arr: Array, a: int, c: int, k: float) -> int:
	var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for tipo in Mesh.ARRAY_INDEX:
		if arr[tipo] == null:
			continue
		var d: Variant = arr[tipo]
		var per: int = d.size() / n
		for j in per:
			var x: Variant = d[a * per + j]
			var y: Variant = d[c * per + j]
			d.append(x if tipo == Mesh.ARRAY_BONES else lerp(x, y, k))
		arr[tipo] = d
	return n
