class_name CameriniShow
extends Node3D
## Dalla porta degli artisti alla platea: vestibolo e corridoio (la pioggia che applaude), camerino della stella con lo
## specchio che dice la verità, foresta dei costumi, tana col settimo letto e la macchina del sole. Coordinate del mondo
## (il nodo sta all'origine del mondo: QuinteShow lo mette a -ORIGINE).
##
## La luce è quella delle stanze di prima (docs/GDD.md, «Il ritorno e il gioco misto»): una rossa dove si entra, un neon freddo che
## sfarfalla in fondo al corridoio, e verso di lui si cammina; delle lampadine a filo una su tre è viva, le altre restano appese, morte.

const VEST := Rect2(-20.6, 39.65, 3.3, 3.55)          ## x, z, largo, fondo
const CORR := Rect2(-32.6, 41.0, 12.0, 2.2)
const CAM := Rect2(-40.4, 39.0, 7.5, 5.6)
const GUARD := Rect2(-40.6, 44.9, 7.8, 2.9)
const TANA := Rect2(-47.7, 45.95, 6.8, 3.3)
const CABINA := Rect2(-54.6, 45.95, 6.7, 3.3)
const ALTO_CORR := 2.5
const ALTO_CAM := 3.55
const PORTA_ARTISTI_X := -18.6
const SPECCHIO_Z := 39.0
## Il vetro: centro x, largo, da dove a dove.
const SPECCHIO := Rect2(-38.45, 0.80, 3.6, 1.45)
## Il vano nascosto dai costumi, nel muro sud del camerino.
const VANO_X := -34.0
const DOVE_COSTUMI_Z := 44.12
const INTERRUTTORE := Vector3(-33.35, 1.25, 39.0)

var specchio: SpecchioGemello
var costumi: Array[CostumiAppesi] = []
var occhi: OcchiRicambio
var _lampade: Array = []        # [OmniLight3D, materiale, energia, x]
## Quali delle sette lampadine del corridoio sono ancora vive.
const VIVE := [1, 4]
var _parato: ShaderMaterial
var _quante := 0
var _pioggia: AudioStreamPlayer3D
var _applauso: AudioStreamPlayer3D
var stanza: Node3D
## La lampadina della foresta dei costumi che può esitare: [luce, materiale del bulbo, energia].
var lampada_costumi: Array = []


static func _box_vano(p: PezziShow, asse_x: bool, a: float, b: float, piano: float, sp: float, alto: float, m: Material, vani := []) -> void:
	# un muro lungo x (o z) da a a b, con vani [centro, largo, alto] o [centro, largo, alto, da]
	var tagli := [[a, b, 0.0, alto]]
	for v: Array in vani:
		var c: float = v[0]
		var l: float = v[1] * 0.5
		var h: float = v[2]
		var da: float = v[3] if v.size() > 3 else 0.0
		var nuovi := []
		for t: Array in tagli:
			if t[3] - t[2] < alto - 0.01 or c - l >= t[1] or c + l <= t[0]:
				nuovi.append(t)
				continue
			nuovi.append([t[0], c - l, 0.0, alto])
			nuovi.append([c + l, t[1], 0.0, alto])
			nuovi.append([c - l, c + l, h, alto - 0.001])
			if da > 0.0:
				nuovi.append([c - l, c + l, 0.0, da])
		tagli = nuovi
	for t: Array in tagli:
		var dl: float = t[1] - t[0]
		var dh: float = t[3] - t[2]
		if dl < 0.01 or dh < 0.01:
			continue
		var c := (float(t[0]) + float(t[1])) * 0.5
		var y := (float(t[2]) + float(t[3])) * 0.5
		p.box(Vector3(dl, dh, sp) if asse_x else Vector3(sp, dh, dl), Vector3(c, y, piano) if asse_x else Vector3(piano, y, c), m, &"legno")


func costruisci() -> void:
	_parato = ShaderMaterial.new()
	_parato.resource_name = "parato"
	_parato.shader = preload("res://scripts/show_quinte/parato.gdshader")
	_parato.set_shader_parameter(&"legno", load(PezziShow.TI + "legno_panca_col.jpg"))
	_parato.set_shader_parameter(&"legno_n", load(PezziShow.TI + "legno_panca_nrm.jpg"))
	_parato.set_shader_parameter(&"stoffa_n", load(PezziShow.TQ + "velluto_nrm.jpg"))
	_parato.set_shader_parameter(&"rumore", load(PezziShow.RUMORE))
	_parato.set_shader_parameter(&"colature", load(PezziShow.COLATURE))
	_corridoio()
	_camerino()
	_guardaroba()
	_tana()


func _lampadina(dove: Vector3, padre: Node3D, energia := 0.55, portata := 3.6, filo := 0.35, ombre := false) -> Array:
	# una lampadina a filo ancora viva: filo, portalampada, bulbo, luce (bianco-calda: si disegna al 40% come tutte le lampade)
	var n := Node3D.new()
	_quante += 1
	n.name = "Lampadina_%d" % _quante
	n.position = dove
	padre.add_child(n)
	var p := PezziShow.new()
	p.tubo(Vector3(0, filo - 0.012, 0), Vector3(0, 0.05, 0), 0.004, PezziShow.nero(), 5)
	p.tubo(Vector3(0, filo - 0.001, 0), Vector3(0, filo - 0.016, 0), 0.035, PezziShow.nero(), 12)
	p.tubo(Vector3(0, 0.075, 0), Vector3(0, 0.03, 0), 0.016, PezziShow.ottone(), 8)
	p.chiudi(n, "Filo", false)
	var b := MeshInstance3D.new()
	b.name = "Bulbo"
	var s := SphereMesh.new()
	s.radius = 0.034
	s.height = 0.082
	s.radial_segments = 14
	s.rings = 8
	b.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.22, 0.12)
	m.roughness = 0.1
	m.emission_enabled = true
	m.emission = Color(1.0, 0.62, 0.26)
	m.emission_energy_multiplier = 3.0
	b.material_override = m
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(b)
	var o := OmniLight3D.new()
	o.name = "Luce"
	o.light_color = Color(1.0, 0.64, 0.30)
	o.light_energy = energia
	o.omni_range = portata
	o.omni_attenuation = 1.3
	o.light_size = 0.03
	o.shadow_enabled = ombre
	o.position.y = -0.05
	o.set_meta(&"risveglio_ignora", true)
	n.add_child(o)
	return [o, m, energia]


# --- 1. La pioggia applaude --------------------------------------------------------------------------------------------

func _corridoio() -> void:
	var p := PezziShow.new()
	var v := VEST
	var c := CORR
	var legno := PezziShow.assi_nere()
	# pavimenti: moquette rossa, spugnosa
	for r: Rect2 in [v, c]:
		# (a est arrivano alla faccia di fuori del muro, a ovest si fermano: lì comincia la stanza dopo)
		p.box(Vector3(r.size.x + 0.2, 0.2, r.size.y + 0.2), Vector3(r.get_center().x + 0.1, -0.1, r.get_center().y + 0.1), PezziShow.moquette(), &"moquette")
		p.box(Vector3(r.size.x + 0.2, 0.15, r.size.y + 0.2), Vector3(r.get_center().x + 0.1, ALTO_CORR + 0.075, r.get_center().y + 0.1), legno, &"legno")
	# la soglia nello spessore del muro della porta degli artisti (il pavimento e l'architrave)
	_box_vano(p, true, v.position.x, v.end.x, v.position.y + 0.06, 0.12, ALTO_CORR, _parato, [[PORTA_ARTISTI_X, 1.05, 2.1]])
	_box_vano(p, true, v.position.x - 0.1, v.end.x, v.end.y + 0.1, 0.2, ALTO_CORR, _parato)
	_box_vano(p, false, v.position.y, v.end.y + 0.2, v.end.x + 0.1, 0.2, ALTO_CORR, _parato)
	_box_vano(p, false, v.position.y, c.position.y, v.position.x - 0.1, 0.2, ALTO_CORR, _parato)
	_box_vano(p, true, c.position.x, c.end.x, c.position.y - 0.1, 0.2, ALTO_CORR, _parato)
	_box_vano(p, true, c.position.x, c.end.x, c.end.y + 0.1, 0.2, ALTO_CORR, _parato)
	# cornici: battiscopa e cimasa
	for z: float in [c.position.y + 0.012, c.end.y - 0.012]:
		p.box(Vector3(c.size.x, 0.13, 0.024), Vector3(c.get_center().x, 0.065, z), legno, &"")
		p.box(Vector3(c.size.x, 0.09, 0.03), Vector3(c.get_center().x, ALTO_CORR - 0.045, z), legno, &"")
	_porte_basse(p)
	_tombino(p, Vector3(-19.7, 0, 42.4))
	# le morte restano appese
	for i in 7:
		if not i in VIVE:
			p.lampadina_morta(Vector3(c.end.x - 0.4 - i * 1.85, ALTO_CORR - 0.36, c.get_center().y))
	p.lampadina_morta(Vector3(v.get_center().x, ALTO_CORR - 0.36, v.get_center().y))
	p.chiudi(self, "Corridoio")
	for i in 7:
		var x := c.end.x - 0.4 - i * 1.85
		if i in VIVE:
			var l := _lampadina(Vector3(x, ALTO_CORR - 0.36, c.get_center().y), self, 2.6, 3.8, 0.36, true)
			l.append(x)
			_lampade.append(l)
	# si entra col rosso della scala di servizio, di fronte alla porta; in fondo, prima del camerino, il neon che chiama
	PezziShow.rossa(self, "RossaVestibolo", Vector3(PORTA_ARTISTI_X - 0.55, 2.25, v.end.y), Vector3.FORWARD, 5.0, 5.8)
	PezziShow.neon(self, "NeonCorridoio", Vector3(c.position.x + 1.25, ALTO_CORR, c.get_center().y), PI * 0.5)
	_pioggia = SuoniShow.continuo(self, "pioggia_scafo_loop")
	_applauso = SuoniShow.continuo(self, "applauso_loop")
	for a: AudioStreamPlayer3D in [_pioggia, _applauso]:
		if a:
			a.position = Vector3(c.position.x - 1.5, 2.0, c.get_center().y)
			a.unit_size = 12.0


## Sei porte basse, sei stelle d'ottone a novanta centimetri da terra, sotto ogni stella un contrassegno, davanti un paio di
## scarpe con le punte al muro.
func _porte_basse(p: PezziShow) -> void:
	var scarpe := preload("res://assets/show_quinte/scarpine.glb")
	var colori := [Color(0.55, 0.62, 0.60), Color(0.85, 0.80, 0.78), Color(0.72, 0.30, 0.26), Color(0.42, 0.55, 0.36), Color(0.52, 0.40, 0.62), Color(0.36, 0.46, 0.68)]
	for i in 6:
		var nord := i % 2 == 0
		var x := -22.6 - (i / 2) * 3.55 - (0.0 if nord else 1.6)
		var z := CORR.position.y if nord else CORR.end.y
		var v := 1.0 if nord else -1.0
		var porta := PezziShow.materiale("porta_bassa", PezziShow.TI + "legno_panca", Color(0.62, 0.55, 0.48), 1.1, 0.5)
		p.box(Vector3(0.70, 1.42, 0.045), Vector3(x, 0.71, z + v * 0.022), porta, &"legno")
		for s: float in [-1.0, 1.0]:
			p.box(Vector3(0.075, 1.52, 0.07), Vector3(x + s * 0.3875, 0.76, z + v * 0.035), PezziShow.assi(), &"")
			p.box(Vector3(0.20, 0.42, 0.012), Vector3(x + s * 0.155, 0.34, z + v * 0.05), PezziShow.assi(), &"")
		p.box(Vector3(0.85, 0.09, 0.075), Vector3(x, 1.505, z + v * 0.0375), PezziShow.assi(), &"")
		p.sfera(Vector3(x + 0.27, 0.62, z + v * 0.075), 0.028, PezziShow.ottone())
		p.tubo(Vector3(x + 0.27, 0.62, z + v * 0.04), Vector3(x + 0.27, 0.62, z + v * 0.07), 0.010, PezziShow.ottone(), 8)
		_stella(p, Vector3(x, 0.98, z + v * 0.047), 0.085, v)
		# il contrassegno, come all'asilo; il cubo non ce l'ha: per lui il cartoncino col sorriso
		var id: StringName = [&"", &"margherita", &"berretto", &"squalo", &"aquilone", &"ape"][i]
		var q := Contrassegni.targhetta(5) if id == &"" else Contrassegni.segno(id, 0.19)
		q.name = "Contrassegno%d" % i
		if id == &"":
			q.scale = Vector3.ONE * 2.2
		q.position = Vector3(x, 0.745, z + v * 0.046)
		q.rotation.y = 0.0 if nord else PI
		add_child(q)
		var sc := scarpe.instantiate() as Node3D
		sc.name = "Scarpine%d" % i
		sc.position = Vector3(x - 0.04 + 0.05 * sin(i * 2.7), 0.0, z + v * 0.24)
		sc.rotation.y = (PI if nord else 0.0) + 0.16 * sin(i * 4.1)
		add_child(sc)
		for g in sc.find_children("*", "MeshInstance3D", true, false):
			var mm := (g as MeshInstance3D).mesh.surface_get_material(0).duplicate() as BaseMaterial3D
			mm.albedo_color = colori[i]
			(g as MeshInstance3D).set_surface_override_material(0, mm)


func _stella(p: PezziShow, c: Vector3, r: float, verso: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cima := Vector3(0, 0, 0.022 * verso)
	for k in 10:
		var a0 := PI * 0.5 + TAU * k / 10.0
		var a1 := PI * 0.5 + TAU * (k + 1) / 10.0
		var q0 := Vector3(cos(a0), sin(a0), 0) * (r if k % 2 == 0 else r * 0.42)
		var q1 := Vector3(cos(a1), sin(a1), 0) * (r if k % 2 == 1 else r * 0.42)
		var tri := [cima, q1, q0] if verso > 0.0 else [cima, q0, q1]
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		for t: Vector3 in tri:
			st.set_normal(n)
			st.add_vertex(t)
	# (con gli indici, come il resto dell'ottone: senza, nella mesh unita le stelle sparivano)
	st.index()
	p.mesh(st.commit(), Transform3D(Basis.IDENTITY, c), PezziShow.ottone())


func _tombino(p: PezziShow, c: Vector3, lato := 0.45) -> void:
	p.box(Vector3(lato + 0.06, 0.006, lato + 0.06), c + Vector3(0, 0.003, 0), PezziShow.nero(), &"")
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.03, 0.014, lato + 0.06), c + Vector3(s * (lato + 0.03) * 0.5, 0.007, 0), PezziShow.ottone(), &"")
		p.box(Vector3(lato, 0.014, 0.03), c + Vector3(0, 0.007, s * (lato + 0.03) * 0.5), PezziShow.ottone(), &"")
	for i in 7:
		p.box(Vector3(0.018, 0.012, lato), c + Vector3(lerpf(-lato, lato, (i + 1) / 8.0) * 0.5, 0.008, 0), PezziShow.ottone(), &"")


# --- 2. Lo specchio dice la verità --------------------------------------------------------------------------------------

func _camerino() -> void:
	var r := CAM
	stanza = Node3D.new()
	stanza.name = "CamerinoStella"
	add_child(stanza)
	var p := PezziShow.new()
	var cx := r.get_center().x
	var cz := r.get_center().y
	p.box(Vector3(r.size.x + 0.5, 0.2, r.size.y + 0.3), Vector3(cx + 0.05, -0.1, cz + 0.15), PezziShow.assi_calpestate(), &"legno")
	p.box(Vector3(4.2, 0.012, 2.9), Vector3(cx - 0.2, 0.006, cz + 0.1), PezziShow.moquette(), &"")
	p.box(Vector3(r.size.x + 0.5, 0.15, r.size.y + 0.3), Vector3(cx + 0.05, ALTO_CAM + 0.075, cz + 0.15), PezziShow.assi_nere(), &"legno")
	_box_vano(p, false, r.position.y, r.end.y + 0.2, r.position.x - 0.1, 0.2, ALTO_CAM, _parato)
	_box_vano(p, false, r.position.y, r.end.y + 0.2, r.end.x + 0.15, 0.3, ALTO_CAM, _parato, [[CORR.get_center().y, 1.0, 2.1]])
	_box_vano(p, true, r.position.x, r.end.x, r.end.y + 0.15, 0.3, ALTO_CAM, _parato, [[VANO_X, 1.15, 2.15]])
	for i in 3:
		p.box(Vector3(r.size.x, 0.16, 0.12), Vector3(cx, ALTO_CAM - 0.08, r.position.y + 0.9 + i * 1.9), PezziShow.assi_nere(), &"")
	_toletta(p)
	_ricambi(p)
	p.chiudi(stanza, "Camerino")
	# davanti ai tutù non si passa; davanti al vano sì, fra i nastri
	var sb := PezziShow.new()
	for t: Vector2 in [Vector2(-36.75, VANO_X - 0.72), Vector2(VANO_X + 0.72, r.end.x)]:
		sb.forma_box(Vector3(t.y - t.x, 2.0, 0.62), Vector3((t.x + t.y) * 0.5, 1.0, DOVE_COSTUMI_Z + 0.05), &"barriera")
	sb.chiudi(stanza, "Sbarra")
	# il muro dello specchio, uno solo per le due stanze
	var q := PezziShow.new()
	_box_vano(q, true, r.position.x, r.end.x, SPECCHIO_Z, 0.06, ALTO_CAM, _parato,
			[[SPECCHIO.position.x + SPECCHIO.size.x * 0.5, SPECCHIO.size.x, SPECCHIO.position.y + SPECCHIO.size.y, SPECCHIO.position.y]])
	q.forma_box(Vector3(SPECCHIO.size.x, SPECCHIO.size.y, 0.06), Vector3(SPECCHIO.position.x + SPECCHIO.size.x * 0.5, SPECCHIO.position.y + SPECCHIO.size.y * 0.5, SPECCHIO_Z), &"vetro")
	q.chiudi(self, "MuroSpecchio")
	# la campana di ricambio, appesa al soffitto come un lampadario: spenta. Il rosa è suo, e lei qui non c'è
	var campana := CampanaRicambio.new()
	campana.name = "CampanaDiRicambio"
	campana.position = Vector3(cx + 0.2, ALTO_CAM, cz + 0.2)
	stanza.add_child(campana)
	occhi = OcchiRicambio.new()
	occhi.name = "OcchiRicambio"
	occhi.position = Vector3(-39.95, 0.915, 41.6)
	occhi.rotation.y = PI * 0.5
	stanza.add_child(occhi)
	# una rossa bassa, di quelle a filo del pavimento, sotto il tavolo degli occhi: di taglio fa leggere le assi e i mobili, e la campana
	# appesa resta una sagoma
	PezziShow.rossa(stanza, "RossaCamerino", Vector3(r.position.x, 0.52, 41.6), Vector3.RIGHT, 3.4, 6.5)
	# una lampadina davanti ai costumi, appesa alla trave: è lì che si passa
	_lampadina(Vector3(-35.0, 2.55, r.position.y + 4.7), stanza, 3.8, 4.2, 0.837)
	# i costumi che nascondono il vano
	var c := CostumiAppesi.new()
	c.name = "CostumiCamerino"
	c.da = Vector3(-36.6, 2.12, DOVE_COSTUMI_Z)
	c.a = Vector3(r.end.x - 0.05, 2.12, DOVE_COSTUMI_Z)
	c.nastri = 86
	c.abiti = 8
	c.varco = Vector3(VANO_X, 2.12, DOVE_COSTUMI_Z)
	c.libero = 0.72
	c.soffitto = ALTO_CAM
	stanza.add_child(c)
	costumi.append(c)
	specchio = SpecchioGemello.new()
	specchio.name = "Specchio"
	add_child(specchio)
	specchio.prepara(self, stanza, c)


## La toletta: il piano lungo sotto lo specchio, la cornice con ventidue lampadine (metà bruciate), barattoli.
func _toletta(p: PezziShow) -> void:
	var s := SPECCHIO
	var cx := s.position.x + s.size.x * 0.5
	var y0 := s.position.y
	var y1 := s.position.y + s.size.y
	p.box(Vector3(s.size.x + 0.5, 0.05, 0.50), Vector3(cx, 0.745, SPECCHIO_Z + 0.28), PezziShow.assi(), &"legno")
	for x: float in [s.position.x - 0.18, cx, s.end.x + 0.18]:
		p.box(Vector3(0.06, 0.72, 0.42), Vector3(x, 0.36, SPECCHIO_Z + 0.27), PezziShow.assi_nere(), &"legno")
	for k: Array in [[Vector3(s.size.x + 0.24, 0.12, 0.05), Vector3(cx, y1 + 0.06, 0)], [Vector3(s.size.x + 0.24, 0.035, 0.05), Vector3(cx, y0 - 0.0175, 0)],
			[Vector3(0.12, s.size.y, 0.05), Vector3(s.position.x - 0.06, (y0 + y1) * 0.5, 0)], [Vector3(0.12, s.size.y, 0.05), Vector3(s.end.x + 0.06, (y0 + y1) * 0.5, 0)]]:
		p.box(k[0], k[1] + Vector3(0, 0, SPECCHIO_Z + 0.055), PezziShow.materiale("cornice", PezziShow.TI + "legno_panca", Color(0.62, 0.48, 0.30), 0.9, 0.45), &"")
	var caso := RandomNumberGenerator.new()
	caso.seed = 3
	var tinte := [Color(0.55, 0.12, 0.25), Color(0.62, 0.54, 0.40), Color(0.20, 0.30, 0.42), Color(0.52, 0.36, 0.14)]
	var messi: Array[Vector3] = []      # (x, z, raggio)
	for i in 13:
		var h := caso.randf_range(0.06, 0.15)
		var rr := caso.randf_range(0.022, 0.045)
		var q := Vector3(lerpf(s.position.x + 0.1, s.end.x - 0.1, caso.randf()), 0.77, SPECCHIO_Z + caso.randf_range(0.12, 0.36))
		# (chi capita addosso a un altro si scosta: due erano uno dentro l'altro)
		for giro in 12:
			for v in messi:
				var via := Vector2(q.x - v.x, q.z - v.y)
				var manca := v.z + rr * 1.05 + 0.006 - via.length()
				if manca > 0.0:
					via = via.normalized() * manca if via.length() > 0.002 else Vector2(manca, 0.0)
					q.x += via.x
					q.z = clampf(q.z + via.y, SPECCHIO_Z + 0.12, SPECCHIO_Z + 0.40)
		messi.append(Vector3(q.x, q.z, rr * 1.05))
		p.tubo(q, q + Vector3(0, h, 0), rr, PezziShow.colore("vasetto%d" % (i % 4), tinte[i % 4], 0.22), 14)
		p.tubo(q + Vector3(0, h, 0), q + Vector3(0, h + 0.018, 0), rr * 1.05, PezziShow.ottone(), 14)


## Le mani di vinile in ordine di misura e la rastrelliera delle bocche, sul muro ovest.
func _ricambi(p: PezziShow) -> void:
	var x := CAM.position.x
	# il piano degli occhi
	p.box(Vector3(0.80, 0.05, 1.20), Vector3(x + 0.45, 0.89, 41.6), PezziShow.assi(), &"legno")
	for z: float in [41.1, 42.1]:
		p.box(Vector3(0.70, 0.87, 0.06), Vector3(x + 0.42, 0.435, z), PezziShow.assi_nere(), &"legno")
	# la rastrelliera: quattro ganci; il quarto è vuoto, e nella polvere c'è la forma di un sorriso
	p.box(Vector3(0.03, 0.46, 3.3), Vector3(x + 0.015, 1.98, 41.25), PezziShow.materiale("polvere_legno", PezziShow.TI + "legno_panca", Color(0.56, 0.49, 0.40), 1.0, 0.95), &"")
	var i := 0
	for tipo: String in ["o", "bacio", "linguaccia", ""]:
		var z := 42.35 - i * 0.5
		p.tubo(Vector3(x + 0.03, 2.14, z), Vector3(x + 0.075, 2.14, z), 0.006, PezziShow.ottone(), 6)
		if tipo != "":
			var b := BocchePlastica.fai(tipo)
			b.position = Vector3(x + 0.0725, 2.0, z)
			b.rotation.y = PI * 0.5
			stanza.add_child(b)
		i += 1
	# le mani di ricambio, di vinile, in ordine di misura, dritte su una mensola
	p.box(Vector3(0.26, 0.03, 1.36), Vector3(x + 0.13, 1.02, 43.42), PezziShow.assi(), &"legno")
	p.forma_box(Vector3(0.30, 1.4, 1.40), Vector3(x + 0.15, 0.7, 43.42), &"legno")
	for z: float in [42.85, 43.99]:
		p.box(Vector3(0.20, 0.16, 0.02), Vector3(x + 0.10, 0.925, z), PezziShow.assi_nere(), &"")
	var vinile := PezziShow.colore("vinile_mani", Color(0.40, 0.42, 0.72), 0.25)
	vinile.clearcoat_enabled = true
	var mesh_mano := PezziDiLei.mano()
	var bb := mesh_mano.get_aabb()
	# (nel modello la mano sta come sta: la si raddrizza sul suo lato più lungo)
	var asse := bb.get_longest_axis_index()
	var dritta := Basis.IDENTITY if asse == 1 else (Basis(Vector3.BACK, PI * 0.5) if asse == 0 else Basis(Vector3.RIGHT, PI * 0.5))
	var c0 := bb.get_center()
	for k in 5:
		var h: float = [0.30, 0.245, 0.20, 0.155, 0.115][k]
		var sc := h / bb.get_longest_axis_size()
		var mm := MeshInstance3D.new()
		mm.name = "ManoDiRicambio%d" % k
		mm.mesh = mesh_mano
		mm.material_override = vinile
		var b := Basis(Vector3.UP, PI * 0.5 + 0.12 * sin(k * 2.0)) * dritta * Basis.from_scale(Vector3.ONE * sc)
		mm.transform = Transform3D(b, Vector3(x + 0.14, 1.035 + h * 0.5, 42.94 + [0.0, 0.29, 0.54, 0.75, 0.91][k]) - b * c0)
		stanza.add_child(mm)
	# nella polvere, le forme di due mani che non ci sono più: una grande e una da bambino
	for q: Array in [[40.32, 0.30], [39.88, 0.13]]:
		p.tubo(Vector3(x + 0.03, 2.17, q[0]), Vector3(x + 0.075, 2.17, q[0]), 0.006, PezziShow.ottone(), 6)
		var sc2: float = float(q[1]) / bb.get_longest_axis_size()
		var fo := MeshInstance3D.new()
		fo.name = "ManoNellaPolvere"
		fo.mesh = mesh_mano
		fo.material_override = PezziShow.colore("senza_polvere", Color(0.13, 0.085, 0.055), 0.6)
		fo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bf := Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(1, 1, 0.02)) * dritta * Basis.from_scale(Vector3.ONE * sc2)
		fo.transform = Transform3D(bf, Vector3(x + 0.0325, 2.12 - float(q[1]) * 0.5, q[0]) - bf * c0)
		stanza.add_child(fo)
	var ombra := BocchePlastica.fai("sorriso")
	ombra.name = "SorrisoNellaPolvere"
	for m in ombra.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = PezziShow.colore("senza_polvere", Color(0.13, 0.085, 0.055), 0.6)
	ombra.scale = Vector3(1, 1, 0.02)
	ombra.position = Vector3(x + 0.0335, 1.99, 42.35 - 3 * 0.5)
	ombra.rotation.y = PI * 0.5
	stanza.add_child(ombra)


func _ready() -> void:
	set_process(true)


## Le lampadine del corridoio si accendono due metri davanti e si spengono dietro; la pioggia diventa applauso.
func _process(delta: float) -> void:
	var pl := GameState.player
	if pl == null or not is_instance_valid(pl) or _lampade.is_empty():
		return
	var g := to_local(pl.global_position)
	var qui := g.x > CORR.position.x - 1.0 and g.x < VEST.end.x + 1.0 and g.z > 39.0 and g.z < 44.0 and absf(g.y) < 3.0
	for l: Array in _lampade:
		var o := l[0] as OmniLight3D
		var x: float = l[3]
		var v := 1.0 if qui and x < g.x + 0.9 and x > g.x - 3.3 else 0.0
		var k := move_toward(o.light_energy / l[2], v, delta * (2.4 if v > 0.0 else 1.1))
		o.light_energy = l[2] * k
		o.visible = k > 0.004
		(l[1] as StandardMaterial3D).emission_energy_multiplier = 3.0 * k
	if _pioggia and _applauso:
		var vicino := qui or (g.x < CORR.position.x and g.x > CAM.position.x and g.z < CAM.end.y and absf(g.y) < 3.0)
		if vicino and not _pioggia.playing:
			_pioggia.play()
			_applauso.play()
		var u := clampf((CORR.end.x - g.x) / CORR.size.x, 0.0, 1.0)
		var dentro := g.x < CORR.position.x - 0.2
		# in fondo è una sala piena; aperta l'ultima porta, è pioggia
		var a := 0.0 if dentro or not vicino else sin(u * PI * 0.5) * 1.58   # (+4 dB: Audio.ALZA_COSE)
		var pi := (0.55 if dentro else cos(u * PI * 0.5) * 1.58) if vicino else 0.0
		var ka := db_to_linear(_applauso.volume_db)
		var kp := db_to_linear(_pioggia.volume_db)
		_applauso.volume_db = linear_to_db(maxf(move_toward(ka, a, delta * 1.6), 0.0005))
		_pioggia.volume_db = linear_to_db(maxf(move_toward(kp, pi, delta * 1.6), 0.0005))
		if not vicino and _pioggia.playing and kp < 0.001 and ka < 0.001:
			_pioggia.stop()
			_applauso.stop()


# --- 3. La foresta dei costumi, la tana ---------------------------------------------------------------------------------

func _guardaroba() -> void:
	var r := GUARD
	var p := PezziShow.new()
	p.box(Vector3(r.size.x + 0.4, 0.2, r.size.y + 0.2), Vector3(r.get_center().x, -0.1, r.get_center().y + 0.1), PezziShow.assi_calpestate(), &"legno")
	p.box(Vector3(r.size.x + 0.4, 0.15, r.size.y + 0.2), Vector3(r.get_center().x, 3.0, r.get_center().y + 0.1), PezziShow.assi_nere(), &"legno")
	_box_vano(p, true, r.position.x, r.end.x, r.end.y + 0.1, 0.2, 2.95, _parato)
	_box_vano(p, false, r.position.y, r.end.y + 0.2, r.end.x + 0.1, 0.2, 2.95, _parato)
	_box_vano(p, false, r.position.y, r.end.y + 0.2, r.position.x - 0.1, 0.2, 2.95, _parato, [[47.0, 1.05, 2.1]])
	_tombino(p, Vector3(-37.02, 0, 45.55))
	p.lampadina_morta(Vector3(-39.2, 2.55, 46.6), 0.375)
	# le due sbarre non si attraversano: si passa nella corsia, e i costumi si scostano
	# (quella a nord finisce prima del vano da cui si arriva)
	for q: Array in [[46.30 - 0.90, VANO_X - 0.75], [46.30 + 0.90, r.end.x - 1.1]]:
		var ovest := r.position.x + 1.0
		p.forma_box(Vector3(float(q[1]) - ovest, 2.0, 0.62), Vector3((float(q[1]) + ovest) * 0.5, 1.0, q[0]), &"barriera")
	p.chiudi(self, "Guardaroba")
	var nv := NastroVero.new()
	nv.name = "UnNastroNonEUnNastro"
	add_child(nv)
	# due sbarre, in mezzo una corsia di un metro e dieci
	for k in 2:
		var c := CostumiAppesi.new()
		c.name = "Costumi%d" % k
		var z := 46.30 + (-0.78 if k == 0 else 0.78)
		c.da = Vector3(r.position.x + 1.1, 2.18, z)
		c.a = Vector3(VANO_X - 0.95 if k == 0 else r.end.x - 1.25, 2.18, z)
		c.nastri = 82 if k == 0 else 95
		c.abiti = 7 if k == 0 else 9
		c.seme = 20 + k
		if k == 0:
			# (dove pende il nastro vero, solo nastri)
			c.varco = NastroVero.DA
			c.libero = 0.2
		add_child(c)
		costumi.append(c)
	# una sola viva, dove si entra: se ne vedono due file, e dal camerino la luce passa fra i nastri. Le altre sono sagome contro la rossa in
	# fondo, di fianco al vano della tana
	lampada_costumi = _lampadina(Vector3(-35.2, 2.55, 46.3), self, 4.2, 4.0, 0.375, true)
	PezziShow.rossa(self, "RossaForesta", Vector3(r.position.x, 2.35, 46.05), Vector3.RIGHT, 3.4, 6.5, 1.6)


func _tana() -> void:
	var t := TANA
	var b := CABINA
	var p := PezziShow.new()
	var lam := PezziShow.lamiera()
	var x0 := b.position.x
	var x1 := t.end.x
	var cx := (x0 + x1) * 0.5
	var z0 := t.position.y
	var z1 := t.end.y
	# (il pavimento finisce dove comincia quello dei costumi, e il vano è un filo più largo del loro: i due muri si toccano, e con le facce sullo
	# stesso piano sfarfallavano)
	p.box(Vector3(x1 - x0 + 0.3, 0.2, 3.65), Vector3(cx - 0.05, -0.1, 45.8 + 3.65 * 0.5), PezziShow.assi_nere(), &"legno")
	p.box(Vector3(x1 - x0 + 0.4, 0.15, z1 - z0 + 0.3), Vector3(cx, 2.95, (z0 + z1) * 0.5), lam, &"metallo")
	# (il muro nord dove c'è il teatro è il suo; a est del teatro ce n'è uno di qui)
	_box_vano(p, true, -44.8, x1, z0 - 0.05, 0.1, 2.9, lam)
	_box_vano(p, true, x0, x1, z1 + 0.1, 0.2, 2.9, lam)
	_box_vano(p, false, z0 - 0.1, z1 + 0.2, x0 - 0.1, 0.2, 2.9, lam)
	_box_vano(p, false, z0 - 0.1, z1 + 0.2, x1 + 0.1, 0.2, 2.9, lam, [[47.0, 1.08, 2.115]])
	# il gradino fra la tana (0) e la platea (-0,36), nel vano del muro del teatro
	p.box(Vector3(1.2, 0.2, 0.32), Vector3(-46.9, -0.28, 45.68), PezziShow.assi(), &"legno")
	# la rete che chiude la cabina
	var xr := b.end.x + 0.08
	for i in 5:
		var z := lerpf(z0, z1, i / 4.0)
		p.tubo(Vector3(xr, 0, z), Vector3(xr, 2.88, z), 0.022, PezziShow.ferro(), 8)
	var rete := MeshInstance3D.new()
	rete.name = "Rete"
	var rq := QuadMesh.new()
	rq.size = Vector2(z1 - z0, 2.80)
	rete.mesh = rq
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://scripts/show_quinte/rete_fili.gdshader")
	rm.set_shader_parameter(&"misura", rq.size)
	rm.set_shader_parameter(&"passo", Vector2((z1 - z0) / 45.0, 0.083))
	rete.material_override = rm
	rete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rete.rotation.y = PI * 0.5
	rete.position = Vector3(xr, 1.45, (z0 + z1) * 0.5)
	add_child(rete)
	p.forma_box(Vector3(0.06, 2.9, z1 - z0), Vector3(xr, 1.45, (z0 + z1) * 0.5), &"metallo")
	# i lettini: sei, di giubbotti di salvataggio. Il settimo posto non c'è più: due corde tagliate dal soffitto, e sotto un
	# rettangolo di pavimento pulito
	for i in 6:
		_lettino(p, Vector3(-41.55 - (i % 3) * 1.30 - (i / 3) * 0.12, 0, z1 - 0.34 - (i / 3) * 0.62), 1.12, 0.52, i)
	# (le misure sono quelle della barca del finale: lì tornano le corde, a 2,7 m l'una dall'altra)
	p.box(Vector3(2.80, 0.004, 1.10), Vector3(-46.32, 0.002, z1 - 0.58), PezziShow.materiale("assi_pulite", PezziShow.TI + "legno_panca", Color(1.0, 0.78, 0.56), 1.6, 0.4), &"")
	var corda := PezziShow.colore("cima", Color(0.52, 0.42, 0.27), 0.95)
	for s: Array in [[-1.35, 0.80], [1.35, 0.62]]:
		var q := Vector3(-46.32 + float(s[0]), 2.88, z1 - 0.58)
		p.tubo(q, q - Vector3(0, float(s[1]) - 0.08, 0), 0.013, corda, 8)
		# il taglio: i trefoli aperti
		for k in 5:
			var a := TAU * k / 5.0
			p.tubo(q - Vector3(0, float(s[1]) - 0.09, 0), q + Vector3(cos(a) * 0.028, -float(s[1]) - 0.015 * (k % 2), sin(a) * 0.028), 0.0045, corda, 5)
		p.tubo(q, q - Vector3(0, 0.05, 0), 0.03, PezziShow.ferro(), 10)
	# il tavolo della sartoria, lungo quanto te
	var tav := Vector3(-45.36, 0.52, 47.38)
	p.box(Vector3(2.02, 0.04, 1.00), tav, PezziShow.assi(), &"legno")
	for k: Vector2 in [Vector2(-0.93, -0.44), Vector2(0.93, -0.44), Vector2(-0.93, 0.44), Vector2(0.93, 0.44)]:
		p.box(Vector3(0.06, 0.5, 0.06), Vector3(tav.x + k.x, 0.25, tav.z + k.y), PezziShow.assi_nere(), &"")
	p.box(Vector3(1.80, 0.05, 0.03), Vector3(tav.x, 0.30, tav.z + 0.44), PezziShow.assi_nere(), &"")
	_cartamodello(p, tav + Vector3(0, 0.0215, 0))
	p.lampadina_morta(Vector3(-51.5, 2.42, 47.5), 0.455)
	# il foglio dei ritagli, inchiodato al muro sopra i lettini
	for k: Vector2 in [Vector2(-0.40, -0.20), Vector2(0.40, -0.20), Vector2(-0.40, 0.20), Vector2(0.40, 0.20)]:
		var q := Vector3(-43.1 + k.x, 1.42 + k.y, z1)
		p.tubo(q, q - Vector3(0, 0, 0.012), 0.004, PezziShow.ferro(), 6)
	p.chiudi(self, "Tana")
	var foglio := MeshInstance3D.new()
	foglio.name = "FoglioDeiRitagli"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.86, 0.46)
	foglio.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://assets/show_quinte/texture/ritagli.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	foglio.material_override = m
	foglio.position = Vector3(-43.1, 1.42, z1 - 0.004)
	foglio.rotation.y = PI
	add_child(foglio)
	_oggetto("res://assets/show_quinte/macchina_del_sole.glb", Vector3(-52.6 + 0.02, 0.0, 46.75), PI * 0.5 + PI, 1.0)
	_oggetto("res://assets/show_quinte/pupazzo_polpo.glb", Vector3(-48.75, 0, 48.55), PI * 0.7, 1.0)
	_oggetto("res://assets/infermeria/orsetto_N.glb", Vector3(-43.45, 0, 47.45), -0.5 + PI, 0.8)
	_oggetto("res://assets/infermeria/trenino_N.glb", Vector3(-44.0, 0, 47.6), 0.7, 0.8)
	# la tana ha la sua lampadina, stretta sui lettini; dietro la rete una rossa, e la macchina del sole in sagoma. E una sopra il vano della
	# platea: da lontano è un puntino, e dice dove si va
	_lampadina(Vector3(-44.4, 2.42, 47.5), self, 7.0, 5.4, 0.455, true)
	PezziShow.rossa(self, "RossaCabina", Vector3(b.position.x, 2.15, 47.4), Vector3.RIGHT, 3.4, 4.6)
	PezziShow.rossa(self, "RossaPlatea", Vector3(-46.9, 2.48, 45.8), Vector3.BACK, 3.8, 4.8)


## Gli spilli del cartamodello (m, dal centro del foglio; li stampa assets_src/show_quinte/cartamodello.py).
const SPILLI: Array[Vector2] = [Vector2(0.002, -0.488), Vector2(-0.172, -0.395), Vector2(-0.359, -0.346), Vector2(-0.518, -0.207), Vector2(-0.664, -0.084), Vector2(-0.848, -0.064), Vector2(-0.854, 0.113), Vector2(-0.670, 0.137), Vector2(-0.652, 0.283), Vector2(-0.834, 0.277), Vector2(-0.973, 0.318), Vector2(-0.848, 0.377), Vector2(-0.660, 0.441), Vector2(-0.514, 0.322), Vector2(-0.379, 0.188), Vector2(-0.189, 0.166), Vector2(-0.002, 0.211), Vector2(0.188, 0.221), Vector2(0.377, 0.232), Vector2(0.566, 0.219), Vector2(0.756, 0.203), Vector2(0.875, 0.295), Vector2(0.840, 0.105), Vector2(0.654, 0.084), Vector2(0.465, 0.076), Vector2(0.275, 0.049), Vector2(0.160, -0.041), Vector2(0.338, -0.162), Vector2(0.516, -0.049), Vector2(0.684, -0.051), Vector2(0.684, -0.178), Vector2(0.514, -0.223), Vector2(0.348, -0.346), Vector2(0.164, -0.268), Vector2(-0.018, -0.184), Vector2(-0.197, -0.121), Vector2(-0.334, -0.174), Vector2(-0.168, -0.289), Vector2(0.021, -0.326), Vector2(0.027, -0.465)]


## Il cartamodello della tua sagoma: quella arancione, con l'occhio, del corridoio dove ti sei svegliato. Con gli spilli.
func _cartamodello(p: PezziShow, c: Vector3) -> void:
	var carta := MeshInstance3D.new()
	carta.name = "Cartamodello"
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 1.0)
	carta.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = preload("res://assets/show_quinte/texture/cartamodello.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 0.9
	carta.material_override = m
	carta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carta.position = c
	add_child(carta)
	var rosso := PezziShow.colore("capocchia", Color(0.62, 0.03, 0.03), 0.18)
	for i in SPILLI.size():
		var q := c + Vector3(SPILLI[i].x, -0.002, SPILLI[i].y)
		var punta := q + Vector3(0.010 * sin(i * 2.4), 0.026, 0.010 * cos(i * 1.7))
		p.tubo(q, punta, 0.0009, PezziShow.ferro(), 4)
		p.sfera(punta, 0.0042, rosso, Vector3.ONE, 6)


## Un lettino fatto di giubbotti di salvataggio: arancione stinto, cinghie, una coperta.
func _lettino(p: PezziShow, c: Vector3, lungo: float, largo: float, i: int) -> void:
	var giubbotto := PezziShow.materiale("giubbotto", PezziShow.TQ + "velluto", Color(0.62, 0.24, 0.07), 0.5, 0.85)
	var cinghia := PezziShow.colore("cinghia", Color(0.09, 0.08, 0.08), 0.7)
	var coperte := [Color(0.40, 0.46, 0.50), Color(0.52, 0.42, 0.34), Color(0.44, 0.24, 0.28), Color(0.30, 0.38, 0.32), Color(0.40, 0.34, 0.48), Color(0.30, 0.36, 0.50), Color(0.62, 0.57, 0.48)]
	var n := maxi(2, int(lungo / 0.38))
	for k in n:
		var x := c.x + (k + 0.5 - n * 0.5) * lungo / n
		var m := CapsuleMesh.new()
		m.radius = 0.095
		m.height = largo
		m.radial_segments = 12
		m.rings = 4
		for s: float in [-0.25, 0.25]:
			p.mesh(m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.05 * lungo / n / 0.38, 1, 1)), Vector3(x + s * lungo / n, 0.095, c.z)), giubbotto)
		p.box(Vector3(0.035, 0.196, largo * 0.9), Vector3(x, 0.098, c.z), cinghia, &"")
	var st := PezziShow.materiale("coperta%d" % i, PezziShow.TQ + "velluto", coperte[i], 0.6, 1.0)
	p.box(Vector3(lungo * 0.62, 0.035, largo + 0.03), Vector3(c.x + lungo * 0.17, 0.205, c.z), st, &"")
	p.box(Vector3(0.10, 0.045, largo + 0.03), Vector3(c.x - lungo * 0.13, 0.215, c.z), st, &"")
	p.sfera(Vector3(c.x - lungo * 0.37, 0.215, c.z), 0.14, PezziShow.materiale("cuscino", PezziShow.TQ + "velluto", Color(0.66, 0.60, 0.50), 0.5, 1.0), Vector3(0.75, 0.38, largo / 0.40), 16)
	p.forma_box(Vector3(lungo, 0.21, largo), Vector3(c.x, 0.105, c.z), &"moquette")


func _oggetto(percorso: String, dove: Vector3, giro: float, scala: float) -> Node3D:
	var n := (load(percorso) as PackedScene).instantiate() as Node3D
	n.position = dove
	n.rotation.y = giro
	n.scale = Vector3.ONE * scala
	add_child(n)
	return n
