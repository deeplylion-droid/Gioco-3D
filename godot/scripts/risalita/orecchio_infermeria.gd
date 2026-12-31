class_name OrecchioInfermeria
extends Node3D
## «Il fonendoscopio» (squadra infermeria, facoltativo: non serve all'enigma). Lo prendi dal collo della bambola; poi, tenendo
## E su un paziente, sul muro delle pozze o sulla grata, il mondo si allontana (quadro «fonendoscopio» del missaggio) e resta
## quello che c'è dentro:
## - l'orsetto sul lettino, la papera, il polpo, l'elefante, la foca: stoffa e mare lontano; il coniglio: niente;
## - il muro nord: la sua sigla; la grata: il mare, e lei più lontana;
## - l'agnello: un cuore, lento. Se resti tre secondi accelera: ha capito che lo sai. Se resti
##   ancora non ce la fa più, e scappa. Dopo, niente.
## Il joypad batte col cuore. Ritorno: [member ascolto] falso.

static var ascolto := true

const SECONDI_CAPITO := 3.0
## Dopo tanto non ce la fa più: salta la corrente e scappa (SalaAttesa.colpo).
const SECONDI_SCAPPA := 6.5
## Quanto dura un battito nel loop (s; genera_infermeria.py) e quanto si affretta.
const BATTITO := 1.15
const FRETTA := 1.65
const STOFFA := &"orecchio_stoffa_loop"
const CUORE := &"orecchio_cuore_loop"
const SIGLA := &"orecchio_nenia"

var infermeria: Node3D
var preso := false
## Quello che si sta ascoltando: il nome del punto, o "".
var su: StringName = &""
var punti := {}

var _raccogli: Interactable
var _voce: AudioStreamPlayer
var _seconda: AudioStreamPlayer
var _t := 0.0
var _battito := 0.0
var _volume := 0.0
var _piastra: Node3D
var _dove := Transform3D.IDENTITY
var _qui_g := Vector3.ZERO


## Un punto da ascoltare: si usa solo col fonendoscopio.
class Punto extends Interactable:
	var chi: StringName
	var orecchio: OrecchioInfermeria
	## Verso dove guarda la superficie (nello spazio del punto) e di quanto la piastra sta fuori dal centro.
	var fuori := Vector3.BACK
	var raggio := 0.1

	func can_interact(_by: Node) -> bool:
		return enabled and orecchio.preso and orecchio.su == &"" and is_visible_in_tree()


func costruisci(inf: Node3D, sala: SalaAttesa) -> void:
	infermeria = inf
	add_to_group(&"persist")
	_raccogli = Interactable.new()
	_raccogli.name = "PrendiFonendoscopio"
	Lingua.segui(_raccogli, func() -> void: _raccogli.prompt = "%s %s" % [Lingua.t("Raccogli"), Lingua.t("Fonendoscopio")])
	_raccogli.gesto = &"prendi"
	_sfera(_raccogli, 0.13)
	var bambola := (inf.get(&"sedia_medico") as Node3D)
	bambola.add_child(_raccogli)
	_raccogli.position = Vector3(0.0, SalaAttesa.SEDUTA_MEDICO + 0.24, 0.10)
	_raccogli.interacted.connect(func(_by: Node): prendi())
	for p in sala.pazienti:
		var n := p["nodo"] as Node3D
		_punto(StringName(String(n.name).to_lower()), n, Vector3(0, 0.15, 0.02), Vector3.BACK, 0.17, 0.085)
	if sala.agnello:
		var a := _punto(&"agnello", sala.agnello.get_parent() as Node3D, Vector3(0, 0.82, 0.10), Vector3.BACK, 0.18, 0.13)
		a.set_meta(&"sala", sala)
	var orso := inf.get(&"orsetto") as Node3D
	if orso:
		_punto(&"orsetto", orso, Vector3(0, 0.13, 0.0), Vector3.BACK, 0.18, 0.09)
	_punto(&"muro", self, Vector3(-1.25, 1.35, -3.2), Vector3.BACK, 0.24, 0.0)
	_punto(&"grata", self, Vector3(0.9, 0.02, 1.35), Vector3.UP, 0.26, 0.0)
	_voce = _lettore("Voce")
	_seconda = _lettore("Seconda")
	_fai_piastra()
	set_process(false)


func _lettore(nome: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.name = nome
	a.bus = &"Testa" if AudioServer.get_bus_index(&"Testa") >= 0 else &"Interfaccia"
	add_child(a)
	return a


func _sfera(a: Area3D, r: float) -> void:
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	c.shape = s
	a.add_child(c)


func _punto(chi: StringName, padre: Node3D, dove: Vector3, fuori: Vector3, r: float, davanti: float) -> Punto:
	var p := Punto.new()
	p.name = "Ascolta" + String(chi).capitalize()
	p.prompt = "Ascolta (tieni premuto)"
	p.gesto = &"nessuno"
	p.chi = chi
	p.orecchio = self
	p.fuori = fuori
	p.raggio = davanti
	_sfera(p, r)
	padre.add_child(p)
	p.position = dove
	p.interacted.connect(func(_by: Node): _comincia(p))
	punti[chi] = p
	return p


## La piastra del fonendoscopio e il suo tubo, che va giù verso di te.
func _fai_piastra() -> void:
	_piastra = Node3D.new()
	_piastra.name = "PiastraFonendoscopio"
	_piastra.visible = false
	add_child(_piastra)
	var metallo := StandardMaterial3D.new()
	metallo.albedo_color = Color(0.72, 0.74, 0.76)
	metallo.metallic = 0.9
	metallo.roughness = 0.22
	var gomma := StandardMaterial3D.new()
	gomma.albedo_color = Color(0.05, 0.055, 0.06)
	gomma.roughness = 0.5
	for d in [[0.024, 0.009, 0.0045, metallo], [0.0255, 0.004, 0.002, gomma], [0.010, 0.016, 0.014, metallo]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = float(d[0]) * 0.94
		c.bottom_radius = d[0]
		c.height = d[1]
		c.radial_segments = 28
		c.rings = 1
		m.mesh = c
		m.material_override = d[3]
		m.position.y = d[2]
		_piastra.add_child(m)
	var tubo := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prima := []
	for i in 15:
		var k := i / 14.0
		# (+Y fuori dalla superficie, +Z in giù: esce di lato e cade verso il petto)
		var q := Vector3(0.0, 0.020 + 0.20 * k * k, 0.012 + 0.30 * k)
		var tg := Vector3(0.0, 0.40 * k, 0.30).normalized()
		var su_ := tg.cross(Vector3.RIGHT)
		var giro := []
		for j in 9:
			var a := TAU * j / 8.0
			giro.append([q + (Vector3.RIGHT * cos(a) + su_ * sin(a)) * 0.0042, Vector3.RIGHT * cos(a) + su_ * sin(a)])
		if i > 0:
			for j in 8:
				for v in [prima[j], giro[j], prima[j + 1], prima[j + 1], giro[j], giro[j + 1]]:
					st.set_normal(v[1])
					st.add_vertex(v[0])
		prima = giro
	tubo.mesh = st.commit()
	gomma.cull_mode = BaseMaterial3D.CULL_DISABLED
	tubo.material_override = gomma
	_piastra.add_child(tubo)


func prendi() -> void:
	if preso:
		return
	preso = true
	_raccogli.enabled = false
	var f := infermeria.get(&"fonendoscopio") as Node3D
	if f:
		f.visible = false
	var g := _giocatore()
	var hud := g.get_node_or_null(^"HUD") as Hud if g else null
	if hud:
		hud.show_message(Lingua.t("Raccolto: %s") % Lingua.t("Fonendoscopio"))


func _giocatore() -> Player:
	var g := GameState.player
	return g if g and is_instance_valid(g) and g.is_inside_tree() else null


func _comincia(p: Punto) -> void:
	if not ascolto or not preso or su != &"":
		return
	su = p.chi
	_t = 0.0
	_battito = 0.0
	_volume = 0.0
	Audio.quadro(&"fonendoscopio", 0.25)
	_voce.pitch_scale = 1.0
	var nome: StringName = &""
	match su:
		&"agnello":
			nome = &"" if (p.get_meta(&"sala") as SalaAttesa).partito else CUORE
		&"muro":
			nome = SIGLA
		&"coniglio":
			nome = &""
		_:
			nome = STOFFA
	_suona(_voce, nome)
	_suona(_seconda, SIGLA if su == &"grata" else &"")
	# la piastra sulla cosa, dalla tua parte, e la mano sinistra che la tiene
	var g := _giocatore()
	var n := (p.global_basis * p.fuori).normalized()
	if su != &"muro" and su != &"grata" and g:
		n = (g.camera.global_position - p.global_position) * Vector3(1, 0.4, 1)
		n = n.normalized()
	var giu := Vector3.DOWN
	if absf(n.dot(giu)) > 0.9 and g:
		giu = g.camera.global_basis.z
	giu = (giu - n * giu.dot(n)).normalized()
	var qui := p.global_position + n * p.raggio
	_piastra.global_transform = Transform3D(Basis(n.cross(giu), n, giu), qui)
	_piastra.visible = true
	var corpo := Corpo.di(g) if g and Corpo.attivo else null
	# ti chini lì: la faccia a due spanne dalla cosa
	_qui_g = g.global_position if g else Vector3.ZERO
	if g:
		var da := g.camera.global_position - qui
		var occhi := qui + da.normalized() * minf(0.62, da.length())
		occhi.y = maxf(occhi.y, qui.y + 0.16)
		RegiaCamera.scena(&"orecchio", Transform3D(Basis.looking_at(qui + Vector3.UP * (0.10 if su != &"grata" else 0.0) - occhi, Vector3.UP if su != &"grata" else -g.global_basis.z), occhi), 0.0, 0.40)
	if corpo:
		_dove = Transform3D(Corpo.base_mano(-giu, n), qui + n * 0.030 + giu * 0.125)
		corpo.mano(Corpo.SINISTRA).vai(_dove, &"pinza", 0.22)
	set_process(true)


func _suona(a: AudioStreamPlayer, nome: StringName) -> void:
	a.stop()
	a.set_meta(&"nome", nome)
	if nome == &"":
		return
	a.stream = Audio.stream_di(nome)
	a.volume_db = -60.0
	Audio.registra(String(nome))
	if AudioLoop.riproduzione_attiva():
		a.play()


func _process(delta: float) -> void:
	var g := _giocatore()
	if su == &"" or g == null:
		smetti()
		return
	var p := punti[su] as Punto
	if su == &"agnello":
		(p.get_meta(&"sala") as SalaAttesa).ascoltato = true
	var lontano := g.global_position.distance_to(_qui_g) > 0.35
	if not Input.is_action_pressed(&"interact") or lontano or GameState.is_dying or not g.input_enabled:
		smetti()
		return
	_t += delta
	_volume = move_toward(_volume, 1.0, delta / 0.35)
	_voce.volume_db = linear_to_db(maxf(_volume, 0.001)) + (0.0 if su in [&"agnello", &"muro"] else -4.0)
	_seconda.volume_db = linear_to_db(maxf(_volume * 0.35, 0.001))
	if su == &"agnello" and not (p.get_meta(&"sala") as SalaAttesa).partito:
		_voce.pitch_scale = lerpf(1.0, FRETTA, smoothstep(SECONDI_CAPITO, SECONDI_CAPITO + 1.6, _t))
		_battito -= delta * _voce.pitch_scale
		if _battito <= 0.0:
			_battito += BATTITO
			Vibrazione.vibra(0.25, 0.45, 0.09, "cuore")
		if _t > SECONDI_SCAPPA:
			(p.get_meta(&"sala") as SalaAttesa).colpo()
	elif su == &"agnello" and _voce.playing:
		_voce.stop()          # (non c'è più)


func smetti() -> void:
	set_process(false)
	if su == &"":
		return
	var a := punti.get(&"agnello") as Punto
	if a:
		(a.get_meta(&"sala") as SalaAttesa).ascoltato = false
	su = &""
	Audio.quadro(&"fonendoscopio", 0.4, false)
	_voce.stop()
	_seconda.stop()
	_piastra.visible = false
	RegiaCamera.lascia(&"orecchio", 0.35)
	var g := _giocatore()
	var corpo := Corpo.di(g) if g and Corpo.attivo else null
	if corpo:
		corpo.mano(Corpo.SINISTRA).lascia(0.35)


## (la zona scaricata o la ripartenza mentre ascolti: il mondo torna)
func _exit_tree() -> void:
	if su != &"":
		smetti()


func save_state() -> Dictionary:
	return {"preso": preso}


func load_state(d: Dictionary) -> void:
	if bool(d.get("preso", false)):
		prendi()
