class_name PartituraFinale
extends Node3D
## Il finale del capitolo, una partitura sola (docs/visione/reparti/tunnel_finale.md, 6 e 7): dallo schianto di lei sul
## portello chiuso all'ultima nota. Ogni riga è una fase a sé, col suo istante e il suo interruttore: spenta una, le altre
## non se ne accorgono. L'orologio è [member t], in secondi dallo schianto, e si ferma con la pausa.
##
## PER LE ALTRE SQUADRE
##   PartituraFinale.accese[&"ombra"] = false        spegne una riga
##   partitura.riga.connect(func(nome, secondi))     comincia la riga "nome" (anche se è spenta: "accesa" lo dice)
##   partitura.sostituisci(&"mani", mia_funzione)    il pezzo vero al posto del mio segnaposto: Callable(partitura), anche
##                                                   con await; la chiama la partitura al suo istante
##   partitura.luogo(u, v, h)                        un punto della stanza: di lato, dal portello, sopra il pavimento (m)
##   I suoni: si chiamano "finale_<cosa>" ([constant SUONI]); finché l'audio non li ha, suona il ripiego.
## Chi arriva da fuori si attacca con un innesto e aspetta il gruppo [constant GRUPPO].
##
## Indietro: SalaSottomarino.finale_050 = true (il finale del 15 novembre).

static func righe() -> Array:
	return RIGHE_STANZA if stanza_mia else RIGHE


signal riga(nome: StringName, secondi: float)
signal finita

const GRUPPO := &"partitura_finale"
## [nome, comincia (s dallo schianto), dura]. Una cosa per volta.
## Dal clic della lanterna in poi la stanza è di racconto (FinaleCulla): la partitura fa il portello, il commiato e lo
## specchio, poi le passa la mano.
const RIGHE := [
	[&"commiato", 2.6, 7.6],      # morde più piano, si richiude, canta, saluta loro, se ne va
	[&"specchio", 10.2, 3.8],     # il vetro nero: la tua giacca, e dietro sei sagome
	[&"culla", 14.0, 0.0],        # da qui racconto: finale_culla.parti(), fino al titolo
]
## La stanza di prima, tutta della partitura (vera: si torna a questa; non è quella del gioco).
static var stanza_mia := false
const RIGHE_STANZA := [
	[&"commiato", 2.6, 7.6],      # morde più piano, si richiude, canta, saluta loro, se ne va
	[&"specchio", 10.2, 3.8],     # il vetro nero: la tua giacca, e dietro sei sagome
	[&"sguardo", 14.0, 5.0],      # ti volti quando hai il coraggio
	[&"lanterna", 19.0, 1.0],     # clic: sei bambini
	[&"disegni", 19.6, 4.4],      # il mare scende sui muri, e sui muri bagnati escono i disegni bianchi
	[&"foglio", 22.0, 14.0],      # te lo porge; ti chini; il disegno
	[&"mare_smette", 27.0, 1.0],  # la nave si raddrizza, l'acqua sui muri si ferma
	[&"girotondo", 36.0, 8.0],    # rialzi gli occhi: si tengono per mano, il cerchio è aperto verso di te
	[&"mano", 37.2, 4.8],         # lo zoccolo di lana: lo prendi tu (E), o a 42 lo prende lui
	[&"gocce", 44.0, 3.0],        # le gocce sui tuoi occhi si fermano, e poi vengono verso di te
	[&"toc_1", 47.0, 0.5],
	[&"teste", 47.35, 1.0],       # sei teste guardano appena sopra la tua spalla
	[&"toc_2", 49.0, 0.5],
	[&"ombra", 49.2, 2.8],        # il rosa dallo zaino, la tua ombra, due braccia che non sono tue, sei nastri
	[&"toc_3", 52.0, 0.5],
	[&"buio", 52.25, 1.75],       # la luce si spegne, come sempre un attimo prima che lei esca
	[&"polso", 54.0, 2.6],        # il segno si riaccende: le mani che ti tengono sono due
	[&"nota", 54.6, 2.0],         # la settima, a bocca chiusa, con la tua voce
	[&"fine", 58.0, 0.0],
]
## Le fasi di prima (SalaSottomarino.fase_finale), dette alle righe nuove: chi le ascolta non cambia.
const FASI := {&"commiato": "stacca", &"specchio": "silenzio", &"sguardo": "girata", &"lanterna": "fermi", &"foglio": "porge",
		&"buio": "nero"}
## Il suono vero, e il ripiego finché non c'è: [nome, volume, tono].
const SUONI := {
	&"finale_toc": [&"disco_lamiera_colpo", -9.0, 1.7], &"finale_lanterna": [&"cassaforte_clic_a", 0.0, 0.8],
	&"finale_acqua": [&"scarico_loop", -16.0, 1.3], &"finale_mare_smette": [&"nave_gemito", -8.0, 0.8],
	&"finale_lana": [&"passo_bagnato", -10.0, 1.4], &"finale_volantino": [&"catena_tirata", -5.0, 0.7],
	&"finale_fiati": [&"", 0.0, 1.0], &"finale_commiato": [&"", 0.0, 1.0], &"finale_settima": [&"", 0.0, 1.0],
}
static var accese := {}

var sala: SalaSottomarino
## Secondi dallo schianto. Negativo: non è cominciata.
var t := -1.0
var in_corso := false
## Quando è cominciata davvero ogni riga (per i test).
var istanti := {}
var bambini: Array[Bambino] = []
var _i := 0
var _altri := {}
var _pl: Player
var _guarda_tu := false
var _nodi := {}
var _vm: Node3D
var _suoni_vivi: Array[Node] = []
var _lampada: Light3D
var _scorre := 0.0
var _scorre_v := 0.0
var _mat_muri: Array[ShaderMaterial] = []
var _mano_presa := false
var _cam_da := Transform3D.IDENTITY


static func accesa(nome: StringName) -> bool:
	return accese.get(nome, true)


func sostituisci(nome: StringName, cosa: Callable) -> void:
	_altri[nome] = cosa


func luogo(u: float, v: float, h := 0.0) -> Vector3:
	var l := sala.lunghezza()
	return sala.to_global(sala._al(sala.punto(l) + sala.direzione(l) * v, sala.destra(l), Vector2(u, sala.piano + SalaSottomarino.SOGLIA + h)))


func _enter_tree() -> void:
	add_to_group(GRUPPO)


func _ready() -> void:
	set_process(false)
	set_process_unhandled_input(false)


## Prepara quello che costa (a porta ancora aperta, mentre lei è lontana): i disegni, l'acqua, la lanterna, lo specchio.
func prepara() -> void:
	if not _nodi.is_empty():
		return
	bambini = sala._bambini_finale
	_nodi["specchio"] = _fai_specchio()
	if not stanza_mia:
		if culla == null:
			crea_culla()
		return
	_nodi["lanterna"] = _fai_lanterna()
	_nodi["muri"] = _fai_muri()
	_nodi["ombra"] = _fai_ombra()
	_in_cerchio()


## La stanza di racconto, nascosta finché lei non se n'è andata.
var culla: FinaleCulla


func crea_culla() -> void:
	culla = FinaleCulla.nuovo()
	add_child(culla)
	# (origine sul pavimento al centro del portello, -Z verso il fondo, +X a destra)
	culla.global_transform = Transform3D(Basis.looking_at(luogo(0.0, 1.0) - luogo(0.0, 0.0), Vector3.UP), luogo(0.0, 0.0))
	culla.visible = false
	culla.process_mode = Node.PROCESS_MODE_DISABLED


## Lei non c'è più, qualunque riga sia spenta: mai un bambino insieme a lei.
func _lei_via() -> void:
	if sala.lei_tunnel and sala.lei_tunnel.stato != LeiTunnel.Stato.VIA:
		sala.lei_tunnel.via()
	sala.lei_stato = SalaSottomarino.Lei.VIA


func _riga_culla(_dura: float) -> void:
	_lei_via()
	set_process_unhandled_input(false)
	sala._guarda_oblo = false
	var s: Dictionary = _nodi["specchio"]
	(s["vista"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
	(s["vetro"] as Node3D).visible = false
	(s["filo"] as Light3D).visible = false
	culla.sagome_per_lo_specchio(false)
	culla.visible = true
	culla.process_mode = Node.PROCESS_MODE_INHERIT
	culla.fase_cambiata.connect(func(f: StringName) -> void: sala._fase("nero" if f == &"fotografia" else String(f)))
	await culla.parti()
	if is_inside_tree():
		_fine()


## Comincia: adesso è lo schianto.
func comincia() -> void:
	prepara()
	_pl = GameState.player
	in_corso = true
	t = 0.0
	_i = 0
	set_process(true)
	set_process_unhandled_input(true)


func _process(delta: float) -> void:
	if not in_corso:
		return
	t += delta
	while in_corso and _i < righe().size() and t >= float(righe()[_i][1]):
		var r: Array = righe()[_i]
		_i += 1
		_comincia_riga(r[0], r[2])
	if _pl and is_instance_valid(_pl):
		_pl.velocity = Vector3.ZERO
		if _guarda_tu:
			_pl.input_enabled = true
			_pl.call(&"_guarda_con_la_levetta", delta)
			_pl.input_enabled = false
	_scorre += _scorre_v * delta
	for m in _mat_muri:
		m.set_shader_parameter(&"scorre", _scorre)
	_specchia()


func _unhandled_input(e: InputEvent) -> void:
	if _guarda_tu and _pl and is_instance_valid(_pl) and e is InputEventMouseMotion:
		_pl.input_enabled = true
		_pl._unhandled_input(e)
		_pl.input_enabled = false
	if e.is_action_pressed(&"interact"):
		_mano_presa = true


func _comincia_riga(nome: StringName, dura: float) -> void:
	istanti[nome] = t
	riga.emit(nome, dura)
	if FASI.has(nome):
		sala._fase(FASI[nome])
	if nome == &"fine":
		_fine()
		return
	if not accesa(nome):
		return
	if _altri.has(nome) and (_altri[nome] as Callable).is_valid():
		(_altri[nome] as Callable).call(self)
		return
	var mia := StringName("_riga_" + nome)
	if has_method(mia):
		call(mia, dura)


func _ancora() -> bool:
	return is_inside_tree() and in_corso


func _aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi, false).timeout


## Il suono [param nome] del finale (o il suo ripiego).
func suona(nome: StringName, dove: Variant = null, volume := 0.0, tono := 1.0) -> Node:
	if Audio.stream_di(nome) != null:
		return Audio.suona(nome, dove, volume, tono)
	var r: Array = SUONI.get(nome, [&"", 0.0, 1.0])
	if r[0] == &"":
		return null
	return Audio.suona(r[0], dove, volume + float(r[1]), tono * float(r[2]))


# --- 0-14: il commiato e lo specchio ----------------------------------------------------------------------------------

## Morde più piano; la pelle si richiude; ti guarda; poi l'occhio passa sopra la tua spalla e saluta loro. Non te.
func _riga_commiato(_dura: float) -> void:
	var lt := sala.lei_tunnel
	if lt == null or lt.stato == LeiTunnel.Stato.VIA:
		return
	var oblo := sala._oblo_chiuso()
	if lt._ap:
		var tw := create_tween()
		tw.tween_property(lt._ap, "speed_scale", 0.35, 1.4)
	suona(&"finale_commiato", oblo)
	_giu_la_lancia()
	await _aspetta(1.4)
	if not _ancora() or not is_instance_valid(lt.lei):
		return
	# la pelle si richiude, la testa torna a pendere, un palmo si posa accanto al viso
	if lt.ha_clip(&"commiato"):
		tw_ferma(lt)
		lt.clip(&"commiato", 0.9)
	await _aspetta(2.4)
	if not _ancora() or not is_instance_valid(lt.lei):
		return
	# alla quarta nota l'occhio ti lascia
	lt.lei.guarda(luogo(0.0, 5.4, 0.85))
	if lt.ha_clip(&"saluta_loro"):
		lt.clip(&"saluta_loro", 0.3)
	await _aspetta(2.4)
	if not _ancora():
		return
	if lt._ap:
		lt._ap.speed_scale = 1.0
	await lt.stacca(0.9)
	sala.lei_stato = SalaSottomarino.Lei.VIA
	if is_instance_valid(lt.lei):
		lt.lei.guarda(Vector3.INF)


func tw_ferma(lt: LeiTunnel) -> void:
	if lt._ap:
		lt._ap.speed_scale = 1.0


func _riga_specchio(dura: float) -> void:
	_luce_stanza(0.0)
	# (mai un bambino insieme a lei: compaiono quando non c'è più)
	while _ancora() and sala.lei_tunnel and sala.lei_tunnel.stato != LeiTunnel.Stato.VIA and accesa(&"commiato") and t < 11.5:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not _ancora():
		return
	_lei_via()
	if stanza_mia:
		for b in bambini:
			b.visible = true
			b.process_mode = Node.PROCESS_MODE_INHERIT
		if not bambini.is_empty():
			sala._tiene_il_foglio(bambini[0])
	else:
		culla.visible = true
		culla.process_mode = Node.PROCESS_MODE_INHERIT
		culla.sagome_per_lo_specchio(true)
		# (tre per lato: in mezzo ci sei tu, e li copriresti)
		for i in culla.attori.size():
			var k := i - 3 if i >= 3 else i - 2
			culla.attori[i].position.x = FinaleCulla.TU.x + (1.28 + 0.36 * absi(k)) * (1.0 if i >= 3 else -1.0)
	var s: Dictionary = _nodi["specchio"]
	(s["vista"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
	(s["vetro"] as Node3D).visible = true
	(s["filo"] as Light3D).visible = true
	(s["tu"] as Node3D).visible = true
	var m: ShaderMaterial = s["mat"]
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter(&"quanto", k), 0.0, 0.92, 1.3)
	for k in 6:
		get_tree().create_timer(0.7 + k * 0.42, false).timeout.connect(func() -> void: suona(&"finale_fiati", luogo(-1.0 + k * 0.4, 4.6, 0.9), 0.0, 0.94 + 0.03 * k))
	await _aspetta(dura + (5.0 if stanza_mia else 0.0))
	if is_instance_valid(self):
		(s["vista"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
		(s["vetro"] as Node3D).visible = false
		(s["tu"] as Node3D).visible = false


## L'oblò è una lente spessa: da questa parte fa da specchio bombato, e in venti centimetri ci sta tutta la stanza.
## La camera sta nel vetro e guarda verso di te; lo shader rivolta l'immagine e la curva.
func _specchia() -> void:
	var s: Dictionary = _nodi.get("specchio", {})
	if s.is_empty() or not (s["vetro"] as Node3D).visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cs := s["cam"] as Camera3D
	cs.environment = cam.environment
	cs.attributes = cam.attributes
	var tu := s["tu"] as CorpoOmbra
	if is_instance_valid(_pl):
		tu.global_transform = Transform3D(Basis(Vector3.UP, _pl.yaw), _pl.global_position)
		tu.posa(&"fermo", 0.0, 1.0)


# --- 14-36: ti volti, la lanterna, i disegni, il foglio -----------------------------------------------------------------

func _riga_sguardo(dura: float) -> void:
	if _pl == null:
		return
	sala._guarda_oblo = false
	_guarda_tu = true
	_giu_la_lancia()
	await _aspetta(dura - 1.5)
	if not _ancora() or not is_instance_valid(_pl):
		return
	# non ti sei voltato: ti volti lo stesso
	var meta := luogo(0.0, 4.6, 0.95) - _pl.get_eye_position()
	var yaw1 := atan2(-meta.x, -meta.z)
	var pitch1 := atan2(meta.y, Vector2(meta.x, meta.z).length())
	_guarda_tu = false
	var y0 := _pl.yaw
	var p0 := _pl.pitch
	var d := wrapf(yaw1 - y0, -PI, PI)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _pl.set_look(y0 + d * k, lerpf(p0, pitch1, k)), 0.0, 1.0, clampf(absf(d) / PI * 1.45, 0.3, 1.45)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## La lancia scende fuori dalla vista: da qui in poi le mani servono ad altro.
func _giu_la_lancia() -> void:
	if _vm or _pl == null:
		return
	_vm = _pl.get_node_or_null(^"Head/Camera3D/ViewModel") as Node3D
	if _vm == null:
		return
	var tv := create_tween()
	tv.tween_property(_vm, "position", _vm.position + Vector3.DOWN * 0.5, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tv.tween_callback(func() -> void: _vm.visible = false)


func _riga_lanterna(_dura: float) -> void:
	(_nodi["specchio"]["filo"] as Light3D).visible = false
	var l: Dictionary = _nodi["lanterna"]
	(l["nodo"] as Node3D).visible = true
	suona(&"finale_lanterna", luogo(0.0, 4.2, 0.2), 0.0)
	_lampada = l["luce"]
	_lampada.light_energy = 0.0
	(l["vetro"] as GeometryInstance3D).visible = true
	# il clic: un colpo, un mancamento, poi resta
	var tw := create_tween()
	for q in [[1.0, 0.04], [0.25, 0.07], [1.0, 0.25]]:
		tw.tween_property(_lampada, "light_energy", float(l["energia"]) * float(q[0]), q[1])


func _riga_disegni(dura: float) -> void:
	(_nodi["muri"] as Node3D).visible = true
	_scorre_v = 1.5
	_suoni_vivi.append(suona(&"finale_acqua", luogo(0.0, 6.5, 1.6)))
	var alto := luogo(0, 5, SalaSottomarino.CAMERA_ALTA + 0.3).y
	var basso := luogo(0, 5, -0.5).y
	var tw := create_tween()
	tw.tween_method(func(q: float) -> void:
		for m in _mat_muri:
			m.set_shader_parameter(&"fronte", q), alto, basso, dura).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Il gesto approvato: te lo porge, ti guarda, la camera scende sul foglio e resta. Poi si rialza: nel girotondo.
func _riga_foglio(dura: float) -> void:
	if bambini.is_empty():
		return
	var b := bambini[0]
	if b.has_method(&"porgi"):
		b.call(&"porgi")
	await _aspetta(3.2)
	if not _ancora():
		return
	sala._fase("foglio")
	if b.has_method(&"guarda_il_foglio"):
		b.call(&"guarda_il_foglio")
	var cam := _camera()
	_cam_da = cam.global_transform
	var fov0 := cam.fov
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var a := sala._sul_foglio()
		# (ci si inginocchia: prima si scende, poi ci si avvicina)
		var giu := smoothstep(0.0, 0.7, k)
		var o := _cam_da.origin.lerp(a.origin, k)
		o.y = lerpf(_cam_da.origin.y, a.origin.y, giu)
		cam.global_transform = Transform3D(_cam_da.basis.slerp(a.basis, k), o)
		cam.fov = lerpf(fov0, sala.foglio_fov, k), 0.0, 1.0, sala.finale_abbassa).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if not _ancora():
		return
	var fermo := create_tween()
	fermo.tween_method(func(_k: float) -> void: cam.global_transform = sala._sul_foglio(), 0.0, 1.0, maxf(dura - 3.2 - sala.finale_abbassa - 0.1, 0.1))


func _riga_mare_smette(_dura: float) -> void:
	suona(&"finale_mare_smette", luogo(0.0, 5.0, 2.0))
	Nave.imposta_forza(0.0, 1.0)
	Nave.trattieni(40.0)
	create_tween().tween_property(self, "_scorre_v", 0.0, 0.8)
	for n in _suoni_vivi:
		if is_instance_valid(n):
			Audio.dissolvi(n, 0.7)
	_suoni_vivi.clear()


# --- 36-47: il cerchio aperto, la mano, le gocce --------------------------------------------------------------------------

func _riga_girotondo(_dura: float) -> void:
	_per_mano()
	var cam := _camera()
	var da := cam.global_transform
	var fov0 := cam.fov
	var occhi := luogo(0.0, 2.15, 1.12)            # in ginocchio
	var mira := luogo(0.0, 4.9, 0.86)
	var a := Transform3D(Basis.looking_at(mira - occhi, Vector3.UP), occhi)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		cam.global_transform = Transform3D(da.basis.slerp(a.basis, k), da.origin.lerp(a.origin, k))
		cam.fov = lerpf(fov0, 66.0, k), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Chi tende la mano. Il pezzo vero è di bambini-squalo (lo zoccolo) e di mani (la tua sinistra).
func _riga_mano(dura: float) -> void:
	_mano_presa = false
	var ultimo := bambini[-1] if not bambini.is_empty() else null
	if ultimo and ultimo.has_method(&"tende_lo_zoccolo"):
		ultimo.call(&"tende_lo_zoccolo")
	var da := t
	while _ancora() and not _mano_presa and t - da < dura:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if _ancora():
		suona(&"finale_lana", luogo(0.4, 2.7, 0.7))
		Vibrazione.vibra(0.25, 0.1, 0.2, "finale")


func _riga_gocce(_dura: float) -> void:
	Percezione.trattieni(1.0)
	await _aspetta(1.3)
	if _ancora():
		Percezione.verso_di_te(true)


# --- 47-58: i tre colpi, da dentro il tuo zaino ----------------------------------------------------------------------------

func _toc(n: int) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# dietro la nuca, un po' sotto: su un vetro
	suona(&"finale_toc", cam.global_position + cam.global_basis.z * 0.45 - cam.global_basis.y * 0.28, 0.0, 1.0 - 0.015 * n)
	RegiaCamera.colpo(Vector3(0, 0, -1), 0.25, 0.3)


func _riga_toc_1(_d: float) -> void:
	_toc(0)


func _riga_toc_2(_d: float) -> void:
	_toc(1)


func _riga_toc_3(_d: float) -> void:
	_toc(2)


## Sei teste si alzano insieme e guardano appena sopra la tua spalla.
func _riga_teste(_dura: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var dove := cam.global_position + cam.global_basis.z * 0.9 + Vector3.UP * 0.75
	for b in bambini:
		b.guarda_qui = dove


## Dal tuo zaino sale il rosa: sul muro in fondo, sopra di loro, la tua ombra; dalle tue spalle si aprono due braccia che
## non sono tue, e scendono sei nastri, uno per bambino. È il foglio.
func _riga_ombra(dura: float) -> void:
	var o: Dictionary = _nodi["ombra"]
	(o["nodo"] as Node3D).visible = true
	var luce := o["luce"] as SpotLight3D
	luce.light_energy = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(luce, "light_energy", float(o["energia"]), 0.9).set_trans(Tween.TRANS_SINE)
	if _lampada:
		tw.tween_property(_lampada, "light_energy", float(_nodi["lanterna"]["energia"]) * 0.10, 0.9)
	# (gli occhi vanno dove guardano loro: su, sul muro)
	var cam := _camera()
	var da := cam.global_transform.basis.orthonormalized()
	var su := Basis.looking_at(luogo(0.0, sala.stanza_fondo, 1.55) - cam.global_position, Vector3.UP)
	var f0 := cam.fov
	tw.tween_method(func(k: float) -> void:
		cam.global_basis = da.slerp(su, k)
		cam.fov = lerpf(f0, 56.0, k), 0.0, 1.0, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_apri_ombra, 0.0, 1.0, dura - 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _riga_buio(_dura: float) -> void:
	_tutto_spento()


func _tutto_spento() -> void:
	(_nodi["lanterna"]["nodo"] as Node3D).visible = false
	(_nodi["ombra"]["nodo"] as Node3D).visible = false
	_luce_stanza(0.0)
	_velo(true)


## Il pezzo vero è di mani: il segno al polso, e due mani che ti tengono. Il segnaposto è solo una luce rosa bassa.
func _riga_polso(_dura: float) -> void:
	pass


func _riga_nota(_dura: float) -> void:
	suona(&"finale_settima", null)


func _fine() -> void:
	in_corso = false
	_vm = null
	_guarda_tu = false
	set_process(false)
	set_process_unhandled_input(false)
	if stanza_mia:
		_velo(true)
		Percezione.verso_di_te(false)
		Percezione.libera()
	finita.emit()


## Il nero davanti a tutto (livello 80, scene che coprono tutto).
func _velo(si: bool) -> void:
	if not _nodi.has("velo"):
		var cl := CanvasLayer.new()
		cl.layer = 80
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.add_child(r)
		add_child(cl)
		_nodi["velo"] = cl
	(_nodi["velo"] as CanvasLayer).visible = si


func _camera() -> Camera3D:
	if is_instance_valid(sala._cam_finale):
		return sala._cam_finale
	var g := get_viewport().get_camera_3d()
	var c := Camera3D.new()
	c.name = "CameraFinale"
	sala.add_child(c)
	if g:
		c.global_transform = g.global_transform
		c.fov = g.fov
		c.environment = g.environment
		c.attributes = g.attributes
		c.near = g.near
		c.cull_mask = g.cull_mask
	c.make_current()
	sala._cam_finale = c
	return c


func _luce_stanza(v: float) -> void:
	for n in sala.find_children("LuceStanza", "Light3D", true, false):
		(n as Light3D).visible = v > 0.0
	for n in sala.find_children("LampadaStanza", "Node3D", true, false):
		var g := (n as Node3D).find_child("globo", true, false) as Node3D
		if g:
			g.visible = v > 0.0


# --- i pezzi ---------------------------------------------------------------------------------------------------------------

## I sei in cerchio aperto verso di te, [di lato, dal portello] (m): il primo (col cubo) a sinistra dell'apertura, l'ultimo a
## destra. Fra uno e l'altro meno di un metro (si tengono per mano), e dai tuoi occhi nessuno copre un altro.
const POSTI: Array[Vector2] = [Vector2(-1.22, 4.05), Vector2(-1.12, 5.0), Vector2(-0.45, 5.65), Vector2(0.45, 5.65), Vector2(1.12, 5.0), Vector2(1.22, 4.05)]
const CERCHIO := Vector2(0.0, 4.85)


func posto(i: int, _n := 6) -> Transform3D:
	var q := POSTI[clampi(i, 0, POSTI.size() - 1)]
	var p := luogo(q.x, q.y)
	var occhi := luogo(0.0, SalaSottomarino.CAMERA_DOVE_GUARDA)
	var c := luogo(CERCHIO.x, CERCHIO.y)
	# (guardano te; quelli ai lati un po' verso il centro)
	var v := (occhi - p).normalized().lerp((c - p).normalized(), 0.22)
	v.y = 0.0
	return Transform3D(Basis.looking_at(v.normalized(), Vector3.UP, true), p)


func _in_cerchio() -> void:
	for i in bambini.size():
		var b := bambini[i]
		var s := b.scale.x
		var x := posto(i, bambini.size())
		b.global_transform = Transform3D(x.basis.scaled(Vector3.ONE * s), x.origin)


func _per_mano() -> void:
	for i in bambini.size():
		var b := bambini[i]
		if b.has_method(&"per_mano"):
			b.call(&"per_mano", i, bambini.size())
		elif i == 0:
			b.osserva()
	if is_instance_valid(sala._foglio):
		sala._foglio.visible = false


## La lanterna da campeggio appesa al soffitto in mezzo a loro: pende con la nave, e quando il mare smette torna a piombo.
func _fai_lanterna() -> Dictionary:
	var n := Node3D.new()
	n.name = "Lanterna"
	n.visible = false
	add_child(n)
	var perno := luogo(0.55, 4.2, SalaSottomarino.CAMERA_ALTA - 0.02)
	n.global_position = perno
	var ferro := sala._mat_ferro()
	var pezzo := func(m: Mesh, y: float, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.position.y = y
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		return mi
	var cil := func(a: float, b: float, h: float) -> CylinderMesh:
		var c := CylinderMesh.new()
		c.top_radius = a
		c.bottom_radius = b
		c.height = h
		c.radial_segments = 20
		return c
	pezzo.call(cil.call(0.004, 0.004, 0.62), -0.31, ferro)
	pezzo.call(cil.call(0.02, 0.075, 0.05), -0.66, ferro)
	pezzo.call(cil.call(0.075, 0.08, 0.05), -0.87, ferro)
	for k in 4:
		var a := TAU * k / 4.0
		(pezzo.call(cil.call(0.004, 0.004, 0.16), -0.765, ferro) as Node3D).position += Vector3(cos(a), 0, sin(a)) * 0.07
	var mv := StandardMaterial3D.new()
	mv.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mv.albedo_color = Color(1.0, 0.72, 0.36) * 1.6
	var vetro := pezzo.call(cil.call(0.045, 0.045, 0.15), -0.765, mv) as MeshInstance3D
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.74, 0.45)
	l.omni_range = 7.5
	l.omni_attenuation = 1.5
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.light_size = 0.03
	l.position.y = -0.77
	l.set_meta(&"risveglio_ignora", true)
	l.set_meta("grafica_priorita_ombra", 0)
	n.add_child(l)
	Nave.appendi(n, perno, 0.8)
	return {"nodo": n, "luce": l, "vetro": vetro, "energia": 1.7}


## L'acqua sui muri e i disegni di cera bianca: centinaia, dal pavimento a un metro e trenta.
func _fai_muri() -> Node3D:
	var n := Node3D.new()
	n.name = "MuriBagnati"
	n.visible = false
	add_child(n)
	var mz := sala.stanza_mezza
	var fo := sala.stanza_fondo
	var c0 := SalaSottomarino.CAMERA_TRATTO
	var h := SalaSottomarino.CAMERA_ALTA
	# [angolo, larghezza, verso dentro]
	var pareti := [[luogo(-mz, c0), luogo(-mz, fo)], [luogo(-mz, fo), luogo(mz, fo)], [luogo(mz, fo), luogo(mz, c0)]]
	var centro := luogo(0, (c0 + fo) * 0.5)
	var acqua := ShaderMaterial.new()
	acqua.shader = load("res://shaders/finale/acqua_sui_muri.gdshader")
	_mat_muri.append(acqua)
	var per_disegno := {}
	var caso := RandomNumberGenerator.new()
	caso.seed = 1997
	var testi: Array[Texture2D] = []
	for f in ["sala_1", "torre_1", "torre_3", "tunnel_1", "tunnel_2", "tunnel_4", "risalita_2", "risalita_3", "inseguimento_1", "inseguimento_3", "tecnici_1", "fiume_1"]:
		var via := "res://assets/ambiente/scarabocchi/scarabocchio_%s.png" % f
		if ResourceLoader.exists(via):
			testi.append(load(via))
	for w in pareti:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var largo := a.distance_to(b)
		var x := (b - a) / largo
		var dentro := (centro - (a + b) * 0.5)
		dentro.y = 0.0
		dentro = dentro.normalized()
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(largo, h)
		q.mesh = qm
		q.material_override = acqua
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(q)
		var base := Basis(Vector3.UP.cross(dentro), Vector3.UP, dentro)
		q.global_transform = Transform3D(base, (a + b) * 0.5 + Vector3.UP * h * 0.5 + dentro * 0.008)
		if testi.is_empty():
			continue
		# i disegni a file storte, fitti, che si sormontano poco
		var alto := 0.16
		while alto < 1.30:
			var lungo := caso.randf_range(0.0, 0.25)
			while lungo < largo - 0.1:
				var k := caso.randi() % testi.size()
				var tx := testi[k]
				var hh := caso.randf_range(0.17, 0.46)
				var ll := hh * float(tx.get_width()) / float(tx.get_height())
				if lungo + ll > largo:
					break
				if not per_disegno.has(k):
					per_disegno[k] = []
				var p := a + x * (lungo + ll * 0.5) + Vector3.UP * (alto + caso.randf_range(-0.12, 0.12)) + dentro * (0.011 + 0.0006 * float(k))
				var giro := caso.randfn(0.0, 0.16)
				per_disegno[k].append(Transform3D(base * Basis(Vector3.BACK, giro) * Basis.from_scale(Vector3(ll, hh, 1.0)), p))
				lungo += ll * caso.randf_range(0.80, 1.05)
			alto += 0.25
	for k in per_disegno:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/finale/pastello_bianco.gdshader")
		m.set_shader_parameter(&"disegno", testi[k])
		_mat_muri.append(m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var qu := QuadMesh.new()
		mm.mesh = qu
		mm.instance_count = per_disegno[k].size()
		var inv := n.global_transform.affine_inverse()
		for i in mm.instance_count:
			mm.set_instance_transform(i, inv * per_disegno[k][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Cera_%d" % k
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


func quanti_disegni() -> int:
	var q := 0
	for c in (_nodi["muri"] as Node3D).get_children():
		if c is MultiMeshInstance3D:
			q += (c as MultiMeshInstance3D).multimesh.instance_count
	return q


func _fai_specchio() -> Dictionary:
	var v := SubViewport.new()
	v.name = "Specchio"
	v.size = Vector2i(512, 512)
	v.world_3d = get_viewport().find_world_3d()
	v.positional_shadow_atlas_size = 0
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	var cam := Camera3D.new()
	v.add_child(cam)
	cam.current = true
	cam.fov = 58.0                       # (ci state tutti: tu davanti, col cappuccio intero, e loro ai lati)
	cam.near = 0.3
	cam.cull_mask &= ~2                  # (senza la lancia in mano)
	var mi := MeshInstance3D.new()
	mi.name = "VetroSpecchio"
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * SalaSottomarino.OBLO_R * 2.0
	mi.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/finale/specchio_oblo.gdshader")
	m.set_shader_parameter(&"riflesso", v.get_texture())
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	var dentro := (luogo(0, 1) - luogo(0, 0)).normalized()
	# (sul vetro dell'oblò, dalla parte della stanza, dentro la cornice)
	mi.global_transform = Transform3D(Basis(Vector3.UP.cross(dentro), Vector3.UP, dentro), sala._oblo_chiuso() + dentro * 0.004)
	cam.look_at_from_position(sala._oblo_chiuso() + dentro * 0.05, luogo(0.0, 5.2, 1.12))
	# un filo di luce dietro di loro, che nella stanza non si vede: nello specchio sono sagome
	var f := SpotLight3D.new()
	f.light_color = Color(0.45, 0.62, 0.75)
	f.light_energy = 5.0
	f.spot_range = 6.0
	f.spot_angle = 62.0
	f.shadow_enabled = false
	f.visible = false
	add_child(f)
	f.look_at_from_position(luogo(0.0, 7.0, 2.6), luogo(0.0, sala.stanza_fondo, 0.7))
	# tu, visto da fuori (squadra mani): la giacca col cappuccio e sotto niente. Lo vede solo questa camera
	var tu := CorpoOmbra.new()
	tu.name = "TuNelVetro"
	tu.solo_ombra = false
	tu.visible = false
	add_child(tu)
	for g in tu.find_children("*", "GeometryInstance3D", true, false):
		Strati.metti(g as GeometryInstance3D, SalaTorre.STRATO_PREPARA)      # (la camera del giocatore non lo prende)
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"vista": v, "cam": cam, "vetro": mi, "mat": m, "filo": f, "tu": tu}


## L'ombra: due burattini da 30 cm davanti a uno spot rosa vicino al portello, SHADOWS_ONLY; sul muro in fondo diventano
## alti due metri e mezzo. Tu coi tuoi contorni, e dalle tue spalle lei.
const OMBRA_LUCE := Vector3(0.0, 0.35, 1.55)
var _burattino: Node3D
var _braccia: Array = []


func _fai_ombra() -> Dictionary:
	var n := Node3D.new()
	n.name = "Ombra"
	n.visible = false
	add_child(n)
	var luce := SpotLight3D.new()
	luce.light_color = Color(1.0, 0.24, 0.46)
	luce.spot_range = 14.0
	luce.spot_angle = 44.0
	luce.spot_angle_attenuation = 0.35
	luce.spot_attenuation = 0.35
	luce.shadow_enabled = true
	luce.shadow_bias = 0.01
	luce.shadow_blur = 0.6
	luce.shadow_caster_mask = 1 << 18
	luce.set_meta(&"risveglio_ignora", true)
	luce.set_meta("grafica_priorita_ombra", 0)     # (senza la sua ombra questa luce non serve a niente)
	n.add_child(luce)
	luce.look_at_from_position(luogo(OMBRA_LUCE.x, OMBRA_LUCE.y, OMBRA_LUCE.z), luogo(0.0, sala.stanza_fondo, 1.75))
	_burattino = MeshInstance3D.new()
	_burattino.name = "Burattino"
	(_burattino as MeshInstance3D).mesh = ArrayMesh.new()
	(_burattino as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	(_burattino as MeshInstance3D).layers = 1 << 18   # strati: fuori scena
	(_burattino as MeshInstance3D).custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	(_burattino as MeshInstance3D).material_override = m
	n.add_child(_burattino)
	_burattino.global_position = _sul_velo(0.0, 1.4)
	_apri_ombra(0.0)
	return {"nodo": n, "luce": luce, "energia": 4.2}


## Un punto del muro in fondo (di lato, alto) riportato sul piano dei burattini, a un metro dalla luce.
func _sul_velo(u: float, h: float) -> Vector3:
	var l := luogo(OMBRA_LUCE.x, OMBRA_LUCE.y, OMBRA_LUCE.z)
	var p := luogo(u, sala.stanza_fondo, h)
	return l + (p - l) / (sala.stanza_fondo - OMBRA_LUCE.y) * 1.0


## Disegna i burattini con le braccia aperte di [param k] (0-1): la sagoma è tutta sul piano del velo, coi contorni pensati
## già sul muro (m): così si sa dove arrivano le mani.
func _apri_ombra(k: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poli := func(pts: Array) -> void:
		for i in range(1, pts.size() - 1):
			for q in [pts[0], pts[i], pts[i + 1]]:
				st.add_vertex(_burattino.to_local(_sul_velo(q.x * 1.15, q.y * 1.12)) if _burattino.is_inside_tree() else Vector3.ZERO)
	var striscia := func(pts: Array, largo: Callable) -> void:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var d := (b - a).normalized().orthogonal()
			var wa: float = largo.call(float(i) / (pts.size() - 1))
			var wb: float = largo.call(float(i + 1) / (pts.size() - 1))
			poli.call([a - d * wa, a + d * wa, b + d * wb, b - d * wb])
	var cerchio := func(c: Vector2, rx: float, ry: float) -> Array:
		var out: Array = []
		for i in 20:
			out.append(c + Vector2(cos(TAU * i / 20.0) * rx, sin(TAU * i / 20.0) * ry))
		return out
	# tu: testa, collo, spalle, giacca, lo zaino che sporge
	poli.call(cerchio.call(Vector2(0.0, 1.92), 0.135, 0.17))
	poli.call([Vector2(-0.07, 1.6), Vector2(-0.07, 1.85), Vector2(0.07, 1.85), Vector2(0.07, 1.6)])
	poli.call([Vector2(0.0, 1.72), Vector2(-0.16, 1.69), Vector2(-0.31, 1.58), Vector2(-0.36, 1.35), Vector2(-0.35, 0.5), Vector2(0.35, 0.5), Vector2(0.36, 1.35), Vector2(0.31, 1.58), Vector2(0.16, 1.69)])
	poli.call([Vector2(0.17, 1.0), Vector2(0.17, 1.80), Vector2(0.42, 1.76), Vector2(0.45, 1.05)])
	# l'orlo dello zaino: sotto non passa luce, e i sei restano neri contro il muro acceso
	poli.call([Vector2(-14.0, -9.0), Vector2(-14.0, 0.74), Vector2(14.0, 0.74), Vector2(14.0, -9.0)])
	# lei: due braccia lunghe che escono dalle tue spalle, si alzano e si aprono; le dita; i nastri che scendono
	for l: float in [-1.0, 1.0]:
		var spalla := Vector2(l * 0.22, 1.62)
		var gomito := spalla + Vector2(l * lerpf(0.05, 1.45, k), lerpf(0.05, 0.80, k))
		var polso := gomito + Vector2(l * lerpf(0.02, 1.75, k), lerpf(0.10, -0.12, k))
		var pts: Array = []
		for i in 13:
			var f := float(i) / 12.0
			pts.append(spalla.lerp(gomito, f).lerp(gomito.lerp(polso, f), f))
		striscia.call(pts, func(f: float) -> float: return lerpf(0.12, 0.062, f) * smoothstep(0.0, 0.12, k))
		var dir := (polso - (pts[10] as Vector2)).normalized()
		for d in 4:
			var ang := (float(d) - 1.5) * 0.24 - l * 0.35
			var v := dir.rotated(ang) * lerpf(0.05, 0.42, k)
			striscia.call([polso, polso + v * 0.55, polso + v + Vector2(0, -0.05 * k)], func(f: float) -> float: return lerpf(0.040, 0.012, f) * smoothstep(0.1, 0.3, k))
		# tre nastri per braccio, uno per testa
		for q in 3:
			var da: Vector2 = pts[6 + q * 3]
			var cade := smoothstep(0.35 + 0.08 * q, 1.0, k)
			if cade <= 0.01:
				continue
			var a := da + Vector2(l * -0.05 * q, 0.0)
			var fino := Vector2(testa_sul_muro(0 if l < 0.0 else 3, q).x, lerpf(da.y, 0.62, cade))
			var np: Array = []
			for i in 15:
				var f := float(i) / 14.0
				np.append(Vector2(lerpf(a.x, fino.x, f * f) + sin(f * 9.0 + q * 2.0 + l) * 0.05 * (1.0 - f), lerpf(a.y, fino.y, f)))
			striscia.call(np, func(f: float) -> float: return lerpf(0.058, 0.022, f))
	st.generate_normals()
	var am := (_burattino as MeshInstance3D).mesh as ArrayMesh
	am.clear_surfaces()
	st.commit(am)


## Dove cade, sul muro in fondo, la testa del bambino [param da] + [param q] vista dai tuoi occhi (di lato, m).
func testa_sul_muro(da: int, q: int) -> Vector2:
	var i := da + q
	if i >= bambini.size():
		return Vector2(-1.5 + 0.6 * i, 0.6)
	var o := Vector2(0.0, 2.15)
	var p := POSTI[clampi(i, 0, POSTI.size() - 1)]
	var f := (sala.stanza_fondo - o.y) / maxf(p.y - o.y, 0.6)
	return Vector2(clampf(o.x + (p.x - o.x) * f, -4.2, 4.2), 0.6)
