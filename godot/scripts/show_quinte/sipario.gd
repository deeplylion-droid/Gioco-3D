class_name SiparioBagnato
extends Node3D
## Il sipario bagnato (sezione 4 del documento): sul palco, col faro fermo e la tua ombra al centro del telo, l'unico
## bersaglio è la boa che tiene chiuso il sipario. L'acqua che la colpisce bagna la stoffa, la stoffa diventa un vetro
## sporco, e dietro c'è lei che guarda la tua ombra. Lo spavento lo scopri tu, con la tua pompa.
##
## Interruttori: [member bagnato_trasparente], [member sorriso].

signal scoperta
signal aperto

enum Fase { ASPETTA, OMBRA, CARTONI, PRONTO, SPARI, VISTA, CEDE, FINITO }

## La boa: al centro del telo, a un metro e novanta da terra (coordinate del teatro).
const BOA := Vector3(0.0, 1.9, TeatroOmbre.TELO_Z + 0.16)
## Dove si sta per avere l'ombra al centro.
const POSTO := Vector3(0.0, 0, -0.9)
## Dopo quanto dal primo colpo si fa trovare, ti vede, e il nodo cede.
const TI_VEDE := 1.9
const MANI := 2.3
const NODO := 3.0
## Quanta luce propria hanno gli spicchi bianchi: quando chiama dalla platea, durante lo spettacolo, sotto il faro.
const BIANCO_CHIAMA := 0.30
const BIANCO_BUIO := 0.03
const BIANCO_FARO := 0.75
const SPILLO := 16.0
const RIMBALZO := 13.0
## Il faro quando sei a tre metri dal telo (di suo è 9): la stoffa riempie tutto quello che vedi, e intera accesa abbagliava.
const FARO_SUL_PALCO := 5.5

@export var bagnato_trasparente := true
@export var sorriso := true
## Il campo si stringe del 20% mentre spari.
@export var stringe := true

var teatro: TeatroOmbre
var regola: OmbraEsca
var spettacolo: SpettacoloOmbre
var fase := Fase.ASPETTA
var boa: Node3D
var bersaglio: WaterHitbox
var lei: LeiOblo
var bocca: Node3D
var _t := 0.0
var _litri := 0.0
var _dal_colpo := 0.0
var _rosa: OmniLight3D
var _spillo: SpotLight3D
var _bianco: StandardMaterial3D
var _sospesa: MeshInstance3D
var _corpo: CorpoLei
var _controluce: OmniLight3D
var _guarda: Node3D
var _mani := 0.0
var _fuori_mira := 0.0
var _sk: Skeleton3D


func prepara(te: TeatroOmbre, re: OmbraEsca, sp: SpettacoloOmbre) -> void:
	teatro = te
	regola = re
	spettacolo = sp
	regola.sul_palco.connect(comincia)
	_fai_boa()
	var g := Node3D.new()
	g.name = "jilly_luci"
	add_child(g)
	# la sua luce, davanti al viso, dietro la stoffa: accende l'occhio e la pelle, non il telo
	_rosa = OmniLight3D.new()
	_rosa.name = "RosaSulViso"
	_rosa.light_color = Color(1.0, 0.42, 0.62)
	# (corta: arriva al viso e alle mani; la pancia resta più scura del viso)
	_rosa.omni_range = 1.25
	_rosa.omni_attenuation = 0.9
	_rosa.light_energy = 0.0
	_rosa.position = Vector3(0.38, 2.22, TeatroOmbre.TELO_Z - 0.06)
	_rosa.light_cull_mask = 0xFFFFF & ~TeloOmbre.STRATO_TELO   # strati: fuori scena (il nodo è appena nato)
	_rosa.visible = false
	_rosa.set_meta(&"risveglio_ignora", true)
	g.add_child(_rosa)
	# quella che passa fra le assi e va dietro il telo
	_controluce = OmniLight3D.new()
	_controluce.name = "RosaSottoIlPalco"
	_controluce.light_color = LeiOmbra.ROSA
	_controluce.omni_range = 4.0
	_controluce.light_energy = 0.0
	_controluce.visible = false
	_controluce.set_meta(&"risveglio_ignora", true)
	g.add_child(_controluce)


## La boa a strisce e il nodo: una boa da ormeggio, infilata nei due teli, con la cima girata due volte.
func _fai_boa() -> void:
	boa = Node3D.new()
	boa.name = "Boa"
	boa.position = BOA
	add_child(boa)
	var p := PezziShow.new()
	# (il bianco ha un filo di luce fredda sua: sotto il faro arancio prenderebbe lo stesso colore della stoffa e sparirebbe)
	_bianco = StandardMaterial3D.new()
	_bianco.resource_name = "boa_bianca"
	_bianco.albedo_color = Color(0.86, 0.88, 0.90)
	_bianco.roughness = 0.45
	_bianco.emission_enabled = true
	_bianco.emission = Color(0.72, 0.88, 1.0)
	_bianco.emission_energy_multiplier = BIANCO_CHIAMA
	var bianco := _bianco
	var rosso := StandardMaterial3D.new()
	rosso.resource_name = "boa_rossa"
	rosso.albedo_color = Color(0.50, 0.03, 0.03)
	rosso.roughness = 0.42
	var corda := PezziShow.colore("cima", Color(0.52, 0.42, 0.27), 0.95)
	var scura := PezziShow.colore("cima_scura", Color(0.10, 0.065, 0.04), 0.95)
	# le cuciture nere fra gli spicchi: la boa si stacca dalla stoffa con qualunque luce
	var inclina := Basis(Vector3.RIGHT, 0.25)
	for i in 8:
		var fi := TAU * i / 8.0
		for y in 10:
			var a := inclina * (Vector3(sin(PI * y / 10.0) * cos(fi), cos(PI * y / 10.0) * 1.12, sin(PI * y / 10.0) * sin(fi)) * 0.156)
			var b := inclina * (Vector3(sin(PI * (y + 1) / 10.0) * cos(fi), cos(PI * (y + 1) / 10.0) * 1.12, sin(PI * (y + 1) / 10.0) * sin(fi)) * 0.156)
			p.tubo(a, b, 0.0075, PezziShow.nero(), 5)
	# spicchi alternati
	for i in 8:
		var a0 := TAU * i / 8.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := 0.155
		for y in 10:
			for x in 4:
				var q := []
				for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var th := PI * (y + d.y) / 10.0
					var fi := a0 + TAU / 8.0 * (x + d.x) / 4.0
					q.append(Vector3(sin(th) * cos(fi), cos(th) * 1.12, sin(th) * sin(fi)))
				for n: int in [0, 2, 1, 0, 3, 2]:
					st.set_uv(Vector2(n % 2, n / 2))
					st.set_normal((q[n] as Vector3).normalized())
					st.add_vertex(q[n] * r)
		# (con gli indici, come il collo che sta nello stesso mucchio: senza, il motore perdeva gli spicchi bianchi e si
		# vedeva attraverso la boa)
		st.index()
		p.mesh(st.commit(), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO), rosso if i % 2 == 0 else bianco)
	p.tubo(Vector3(0, 0.15, 0.04), Vector3(0, 0.24, 0.05), 0.035, bianco, 12)
	for g: Array in [[0.115, 0.0, 0.0], [-0.115, 0.0, 0.0]]:
		var n := 26
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1.0) / n
			var inc := inclina
			p.tubo(inc * Vector3(cos(a) * 0.128, g[0], sin(a) * 0.128), inc * Vector3(cos(b) * 0.128, g[0], sin(b) * 0.128), 0.013, scura, 6)
	for s: float in [-1.0, 1.0]:
		# i due capi della cima: escono dal nodo e cadono dritti lungo la stoffa
		var a := inclina * Vector3(s * 0.12, -0.10, 0.03)
		var lungo := 0.52 if s > 0.0 else 0.38
		for k in 9:
			var u := (k + 1.0) / 9.0
			var b := Vector3(s * (0.12 + 0.025 * sin(minf(u * 3.0, 1.0) * PI) - 0.02 * u), -0.10 - lungo * u, lerpf(0.0, -0.105, minf(u * 2.5, 1.0)) + 0.006 * sin(u * 7.0))
			p.tubo(a, b, 0.012, scura, 6)
			a = b
		p.sfera(a, 0.021, scura, Vector3.ONE, 8)
	p.chiudi(boa, "Boa")
	# la cima a cui sta appesa, dalla corda del telo fin giù al collo della boa
	_sospesa = MeshInstance3D.new()
	_sospesa.name = "CimaDellaBoa"
	var ci := CylinderMesh.new()
	ci.top_radius = 0.015
	ci.bottom_radius = 0.015
	ci.radial_segments = 7
	ci.rings = 1
	ci.height = 1.0
	_sospesa.mesh = ci
	_sospesa.material_override = scura
	add_child(_sospesa)
	_tendi()
	# prima dello spettacolo, un filo di luce solo su di lei: dalla porta della platea è l'unica cosa che chiama
	var gs := Node3D.new()
	gs.name = "LuceSpillo"
	add_child(gs)
	_spillo = SpotLight3D.new()
	_spillo.name = "SpilloSullaBoa"
	_spillo.light_color = Color(1.0, 0.86, 0.66)
	_spillo.light_energy = SPILLO
	_spillo.spot_range = 9.0
	_spillo.spot_angle = 14.0
	_spillo.spot_angle_attenuation = 1.6
	_spillo.spot_attenuation = 0.5
	_spillo.light_volumetric_fog_energy = 0.4
	_spillo.position = Vector3(0.0, 6.9, 2.6)
	_spillo.set_meta(&"risveglio_ignora", true)
	gs.add_child(_spillo)
	_spillo.look_at_from_position(_spillo.position, BOA, Vector3.UP) if not is_inside_tree() else _spillo.look_at(to_global(BOA), Vector3.UP)
	teatro.telo.rimanda(&"spillo", _spillo.light_color, RIMBALZO)
	teatro.telo.rimbalzo.omni_range = 12.0
	teatro.accendi_lampadine(0.0, 0.0, 0.0, 0.15)
	bersaglio = WaterHitbox.new()
	bersaglio.add_to_group(WaterHitbox.SOTTO_LA_PELLE)
	bersaglio.name = "BersaglioBoa"
	var cs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.24
	cs.shape = sf
	bersaglio.add_child(cs)
	boa.add_child(bersaglio)
	bersaglio.water_hit.connect(_su_getto)


## La cima segue la boa finché il nodo tiene; poi resta a pendere, vuota.
func _tendi() -> void:
	var su := Vector3(BOA.x, 6.25, TeatroOmbre.TELO_Z + 0.05)
	var giu := boa.position + boa.basis * Vector3(0, 0.235, 0.05)
	var d := giu - su
	var y := -d.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	_sospesa.transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), (su + giu) * 0.5)


## Lo spillo di luce sulla boa: acceso finché lo spettacolo deve cominciare. Durante lo spettacolo la boa è quasi buia.
func chiama(si: bool) -> void:
	var tw := create_tween()
	if si:
		_spillo.visible = true
	tw.tween_property(_spillo, "light_energy", SPILLO if si else 0.0, 1.2)
	tw.parallel().tween_property(_bianco, "emission_energy_multiplier", BIANCO_CHIAMA if si else BIANCO_BUIO, 1.2)
	# (la stoffa accesa rimanda un filo di luce in platea: si vede dove si cammina, e niente di più)
	teatro.telo.rimanda(&"spillo", _spillo.light_color, RIMBALZO if si else 0.0)
	teatro.accendi_lampadine(0.0, 0.0, 0.0, 0.15 if si else 0.0)
	if not si:
		tw.tween_callback(func(): _spillo.visible = false)


## Comincia sul palco (anche ripartendo dal checkpoint).
func comincia() -> void:
	if fase != Fase.ASPETTA:
		return
	fase = Fase.OMBRA
	_t = 0.0
	_bianco.emission_energy_multiplier = BIANCO_FARO
	regola.faro.energia = FARO_SUL_PALCO
	Regista.copione(&"sipario_bagnato", true)
	if regola.faro.acceso == false:
		_buio_e_luce()


func _buio_e_luce() -> void:
	# la luce rosa passa sotto le assi, da sotto i tuoi stivali a dietro il telo
	_controluce.visible = true
	_controluce.position = Vector3(-3.4, -0.75, 1.6)
	var tw := create_tween()
	tw.tween_property(_controluce, "light_energy", 5.0, 0.5)
	tw.parallel().tween_property(_controluce, "position", Vector3(0.0, -0.75, -3.6), 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_controluce, "light_energy", 0.0, 0.7)
	tw.tween_callback(func(): _controluce.visible = false)
	tw.tween_interval(0.5)
	tw.tween_callback(func():
		regola.faro.punta(regola._mira(teatro.to_global(POSTO)), true)
		regola.faro.accendi())


func _giocatore() -> Player:
	var p := GameState.player
	return p if p and is_instance_valid(p) else null


func _process(delta: float) -> void:
	if fase == Fase.ASPETTA or fase == Fase.FINITO:
		return
	var p := _giocatore()
	if p == null:
		return
	_t += delta
	var l := teatro.to_local(p.global_position)
	var ls := spettacolo.lastra
	ls.t += delta
	if regola.faro.acceso:
		# il faro sta fermo sul centro: se ti sposti di poco ti segue, la tua ombra resta grande quanto te
		var m := teatro.to_global(Vector3(clampf(l.x, -1.6, 1.4), 0, clampf(l.z, -1.9, -0.4)))
		regola.faro.punta(regola._mira(m))
	match fase:
		Fase.OMBRA:
			# (la luce sul palco torna sempre)
			if _t > 4.0 and not regola.faro.acceso:
				regola.faro.accendi()
			if _t > 4.6 and regola.faro.acceso and l.x > -3.6:
				_prepara_lei()
				ls.x_ombra = 840.0
				ls.k = 0.0
				ls.giu = 0.0
				ls.modo = &"presi_per_mano"
				spettacolo.vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				teatro.telo.usa_lastra(spettacolo.vista.get_texture(), 1.0)
				teatro.telo.parametro(&"ombre_davanti", 1.0)
				teatro.telo.parametro(&"sfocato", 1.2)
				fase = Fase.CARTONI
				_t = 0.0
		Fase.CARTONI:
			var xo := clampf(regola.x_ombra(p.global_position), -4.0, 4.0)
			ls.x_ombra = lerpf(ls.x_ombra, (xo + TeloOmbre.LARGO * 0.5) * 100.0, 1.0 - exp(-delta * 3.0))
			ls.k = smoothstep(0.0, 1.6, _t) * (1.0 - smoothstep(6.6, 7.2, _t))
			ls.giu = smoothstep(5.0, 5.7, _t)
			if _t > 7.3:
				_togli_cartoni()
				fase = Fase.PRONTO
				_t = 0.0
		Fase.PRONTO:
			# (chi non spara: a venti secondi la boa dondola)
			boa.rotation.z = 0.10 * sin(_t * 2.4) * smoothstep(20.0, 22.0, _t)
			_tendi()
		Fase.SPARI, Fase.VISTA:
			_dal_colpo += delta
			_scopri(p, delta)
	if lei and lei.lei and lei.lei.visible and fase >= Fase.SPARI and fase < Fase.CEDE:
		_mani_sulla_stoffa(delta)


func _togli_cartoni() -> void:
	spettacolo.lastra.modo = &"vuota"
	spettacolo.vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	teatro.telo.parametro(&"ombre_davanti", 0.0)
	teatro.telo.usa_lastra(null, 0.0)


## Lei al suo posto, dietro la stoffa, prima che serva: il viso a venti centimetri, che guarda la tua ombra.
func _prepara_lei() -> void:
	if lei:
		return
	lei = LeiOblo.new()
	lei.name = "LeiDietroLaStoffa"
	add_child(lei)
	lei.mostra(teatro.to_global(Vector3(0, BOA.y - 0.06, TeatroOmbre.TELO_Z - 0.10)), Vector3.BACK, "schiacciata")
	lei._luce.light_energy = 0.0
	lei._luce.visible = false
	lei.lei.visible = false
	var sk := lei.lei._instance.find_children("*", "Skeleton3D", true, false)
	_sk = sk[0] as Skeleton3D if sk.size() > 0 else null
	# (la luce che ha dentro, sotto la vita, rubava l'occhio al viso)
	_corpo = CorpoLei.di(lei.lei)
	if _corpo:
		_corpo.mette(&"luce", 0.08, 0.01)
	# l'occhio non segue ancora te: guarda la tua ombra
	_guarda = lei.lei._bersaglio
	if sorriso:
		_metti_bocca()


## Il sorriso di plastica, tenuto dalla ventosa, messo al contrario.
func _metti_bocca() -> void:
	bocca = BocchePlastica.fai("sorriso")
	add_child(bocca)


func _su_getto(litri: float, punto: Vector3, _dir: Vector3) -> void:
	if fase < Fase.CARTONI:
		return
	if fase == Fase.CARTONI or fase == Fase.PRONTO:
		_togli_cartoni()
		fase = Fase.SPARI
		_dal_colpo = 0.0
		if lei == null:
			_prepara_lei()
		lei.lei.visible = true
		# lo sguardo si stringe da solo, appena: ci stai mirando
		if stringe:
			RegiaCamera.campo(&"sipario_bagnato", -11.0, 2.6)
		_rosa.visible = true
		if bagnato_trasparente:
			teatro.telo.parametro(&"trasparente", 1.0)
		Audio.silenzio(3.0) if Audio.has_method(&"silenzio") else null
	_litri += litri
	# l'acqua gira intorno alla boa e prende la stoffa dietro
	var c := teatro.to_global(Vector3(BOA.x, BOA.y, TeatroOmbre.TELO_Z))
	var caso := Vector3(randf_range(-0.34, 0.34), randf_range(-0.26, 0.34), 0)
	teatro.telo.bagna(c + caso, 0.30, 0.10)
	teatro.telo.bagna(Vector3(punto.x, punto.y, c.z), 0.26, 0.05)


func _scopri(p: Player, delta: float) -> void:
	var t := _dal_colpo
	# la macchia si allarga da sola, piano, anche se il getto trema: la stoffa beve
	var c := teatro.to_global(Vector3(BOA.x, BOA.y, TeatroOmbre.TELO_Z))
	if t < NODO:
		var r := 0.20 + 0.42 * smoothstep(0.0, 2.0, t)
		teatro.telo.bagna(c + Vector3(randf_range(-r, r), randf_range(-r * 0.5, r * 0.6), 0), 0.24, 0.13)
		if t > 0.9:
			teatro.telo.bagna(c + Vector3(randf_range(-0.22, 0.22), -0.40 - 0.18 * smoothstep(0.9, 1.6, t), 0), 0.15, 0.20)
	# il getto spinge la boa in su e di lato: dove stavi mirando adesso c'è l'occhio
	var su := smoothstep(0.10, 0.85, t)
	boa.position = BOA + Vector3(-0.66 * su, 0.44 * su + 0.02 * sin(t * 23.0) * su, 0.05 * su)
	_tendi.call_deferred()
	boa.rotation = Vector3(-0.35 * su, 0.0, 0.75 * su + 0.05 * sin(t * 19.0) * su)
	_rosa.light_energy = 2.4 * smoothstep(0.15, 1.1, t)
	# il faro cala appena: più buio di qua, più luce di là
	regola.faro.energia = lerpf(FARO_SUL_PALCO, 0.75, smoothstep(0.0, 1.1, t))
	# la pupilla: prima l'ombra (la stoffa davanti a lei), poi te
	if _guarda and is_instance_valid(_guarda):
		var ombra := c + Vector3(-0.10, -0.42, 0.10)
		var te := p.get_eye_position()
		_guarda.global_position = ombra.lerp(te, smoothstep(TI_VEDE, TI_VEDE + 0.16, t))
	if fase == Fase.SPARI and t >= TI_VEDE:
		fase = Fase.VISTA
		scoperta.emit()
	if t >= MANI:
		_mani = move_toward(_mani, 1.0, delta * 2.4)
	if t >= NODO:
		_cede()


## I palmi e il viso gonfiano la stoffa dove sono davvero le ossa.
func _mani_sulla_stoffa(_delta: float) -> void:
	if _sk == null or not is_instance_valid(_sk):
		return
	var s := _sk
	var z := teatro.to_global(Vector3(0, 0, TeatroOmbre.TELO_Z)).z
	var punti := []
	for lato: String in ["L", "R"]:
		var i := s.find_bone("mano." + lato)
		if i < 0:
			continue
		var q := (s.global_transform * s.get_bone_global_pose(i)) * Vector3(0, 0.12, 0)
		q.z = z
		punti += TeloOmbre.mano(q, 0.15 * _mani, 0.35 if lato == "L" else -0.35, 1.2)
	# il viso, appena: la fronte che si appoggia
	var o := lei.get_eye_position()
	o.z = z
	punti.append([o + Vector3(0, 0.05, 0), 0.34, 0.05 + 0.05 * _mani])
	teatro.telo.premi(punti)
	if bocca:
		var occhio := lei.get_eye_position()
		bocca.global_transform = Transform3D(Basis(Vector3.FORWARD, PI + 0.12) , Vector3(occhio.x + 0.03, occhio.y - 0.42, teatro.to_global(Vector3(0, 0, TeatroOmbre.TELO_Z)).z - 0.05))
		bocca.visible = lei.lei.visible


## Il nodo cede: i teli scappano, non c'è nessuno, e sull'acqua gira piano il sorriso.
func _cede() -> void:
	if fase >= Fase.CEDE:
		return
	fase = Fase.CEDE
	bersaglio.collision_layer = 0
	SuoniShow.suona(self, "nodo_cede", boa.global_position, 0.0)
	# un fotogramma di stoffa, poi lei non c'è: se n'è andata mentre il telo ti passava davanti
	teatro.telo.apri(0.55)
	var tw := create_tween()
	tw.tween_interval(0.10)
	tw.tween_callback(func():
		if _corpo and is_instance_valid(_corpo):
			_corpo.lascia(&"luce")
		lei.via()
		_rosa.visible = false
		teatro.telo.premi([]))
	# la boa cade sul palco e rotola fino al bordo del canale
	tw.parallel().tween_property(boa, "position", Vector3(0.35, 0.16, -2.0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(boa, "position", Vector3(0.9, 0.16, -1.55), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(boa, "rotation", Vector3(-1.2, 0.6, -2.4), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	teatro.acqua.splash(teatro.to_global(Vector3(0, 0, -3.7)), 1.6)
	if bocca:
		_bocca_a_galla()
	RegiaCamera.campo(&"sipario_bagnato", 0.0, 1.2)
	regola.faro.energia = 9.0
	regola.stato = OmbraEsca.Stato.FINITO
	Regista.progresso(&"sipario_bagnato")
	Regista.copione(&"sipario_bagnato", false)
	fase = Fase.FINITO
	aperto.emit()


## Il sorriso galleggia nel canale, a pancia in su, e gira piano.
func _bocca_a_galla() -> void:
	bocca.visible = true
	bocca.global_transform = teatro.global_transform * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.15, TeatroOmbre.PELO + 0.02, -3.55))
	var giro := create_tween().set_loops()
	giro.tween_method(func(a: float):
		if is_instance_valid(bocca):
			bocca.global_basis = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.05 * sin(a * 5.0))
			bocca.position.y = TeatroOmbre.PELO + 0.02 + 0.008 * sin(a * 9.0), 0.0, TAU, 26.0)


## Già aperto (ripartendo dopo).
func gia_aperto() -> void:
	fase = Fase.FINITO
	teatro.telo.apri(0.01)
	boa.position = Vector3(0.9, 0.16, -1.55)
	bersaglio.collision_layer = 0
