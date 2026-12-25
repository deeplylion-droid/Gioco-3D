class_name MenuVisite
extends Node3D
## Le visite del titolo «Il vetro»: il titolo si ricorda di te. Le sceglie MenuRegia, questa le mette in scena sopra
## MenuScena, senza toccare le voci:
## - &"ritorno" (c'è una partita a metà: una morte, un'uscita): il piedistallo è vuoto, lei è già qui davanti, di spalle. Si
##   gira quando scegli Continua ([method girati]);
## - &"alba" (capitolo finito): l'acqua è calma, sul piedistallo c'è il cubo, lei non c'è. La sua luce è lontana, sotto;
## - di notte vera (0-5) si somma alle altre, tranne l'alba: [method notte]. Le lampadine rosse si spengono una per volta, e
##   sotto ognuna, un attimo prima, passa la sua luce. Le spegne lei.

const CUBO := "res://assets/models/bambini/bambino_cubo_calmo.glb"
## Lei di spalle: metri dalla camera e a destra.
const DISTANZA := 1.5
const A_DESTRA := 0.66
## In quanto si gira (s).
const GIRO := 0.8
## Le lampadine rosse della notte: angolo sul muro (x) e quota. Le prime due sono quelle di sempre.
const LAMPADINE := [Vector2(-11.3, 5.0), Vector2(-5.0, 5.4), Vector2(-1.2, 5.6), Vector2(3.6, 5.5), Vector2(10.6, 5.0)]
const T_PRIMA := 9.0
const T_PASSO := 6.5

var scena: MenuScena
var visita := &"normale"
## 1 di spalle, 0 girata.
var spalle := 1.0
var vicino := 0.0
## Di spalle e ferma, ogni tanto le pare di sentire qualcosa: quando, e di quanto si è girata l'ultima volta (gradi).
var ascolta_a := 0.0
var girate: Array[float] = []
var _tw_testa: Tween
var _caso := RandomNumberGenerator.new()
var cubo: Node3D
## Le luci rosse della notte, nell'ordine in cui le spegne; quante ne ha già spente.
var rosse: Array[LuceEmergenza] = []
var spente := 0
var _notte := false
var _t := 0.0
var _bordo: SpotLight3D
var _fondo: OmniLight3D


func prepara(quale: StringName, vecchie: Array) -> void:
	visita = quale
	match quale:
		&"ritorno":
			_ritorno()
		&"alba":
			_alba(vecchie)


# --- Il ritorno --------------------------------------------------------------------------------------

func _ritorno() -> void:
	_caso.randomize()
	ascolta_a = _caso.randf_range(20.0, 40.0)
	scena.regia.marea = false
	scena.di_spalle = true
	if scena.vivo:
		scena.vivo.lascia(&"luce")
		scena.vivo.stato(&"curiosa", 0.1)
	# il bordo dei capelli, da davanti a lei; e il rosa dell'acqua da sotto
	_bordo = SpotLight3D.new()
	_bordo.name = "BordoDiSpalle"
	_bordo.light_color = Color(0.72, 0.84, 1.0)
	_bordo.light_energy = 1.6
	_bordo.spot_range = 5.0
	_bordo.spot_angle = 32.0
	_bordo.light_volumetric_fog_energy = 0.0
	add_child(_bordo)
	_fondo = OmniLight3D.new()
	_fondo.name = "RosaDiSpalle"
	_fondo.light_color = Color(1.0, 0.30, 0.58)
	_fondo.light_energy = 0.36
	_fondo.omni_range = 2.6
	_fondo.light_specular = 0.2
	_fondo.light_volumetric_fog_energy = 0.0
	add_child(_fondo)


## Dov'è lei, di spalle o mentre si gira.
func posto() -> Transform3D:
	var cam := scena.camera
	var f := -cam.global_basis.z
	var avanti := Vector3(f.x, 0, f.z).normalized()
	var destra := avanti.cross(Vector3.UP)
	var p := cam.global_position + avanti * lerpf(DISTANZA, 1.12, vicino) + destra * lerpf(A_DESTRA, 0.36, vicino)
	# la testa sta 3,95 m sopra la sua origine; respira appena
	p.y = scena.livello + 0.27 - 3.95 + 0.012 * sin(_t * 1.3)
	return Transform3D(Basis.looking_at(avanti, Vector3.UP).rotated(Vector3.UP, PI * spalle + 0.05 * sin(_t * 0.31) * spalle), p)


## Hai scelto Continua: si gira. Ritorna in quanti secondi ha finito (0 se non c'è).
func girati() -> float:
	if visita != &"ritorno" or spalle <= 0.0:
		return 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, ^"spalle", 0.0, GIRO).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, ^"vicino", 1.0, GIRO * 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_testa_a(Vector3.ZERO, GIRO * 0.5)
	if scena.vivo:
		scena.vivo.pupilla_a(1.9, GIRO)
	scena.occhio_da_vicino(true)
	return GIRO


## Hai scelto Nuova partita: non si gira. Abbassa la testa.
func abbassa() -> void:
	if visita == &"ritorno" and spalle >= 1.0:
		spalle = 1.0
		ascolta_a = INF
		_testa_a(Vector3(0.0, 0.42, 0.05), 0.9)


## Pochi gradi, mai come l'ultima volta; resta un momento, e torna ferma.
func _ascolta() -> void:
	var g := 0.0
	var prima := girate[-1] if not girate.is_empty() else 0.0
	while g == 0.0 or absf(g - prima) < 3.0:
		g = _caso.randf_range(5.0, 13.0) * (1.0 if _caso.randf() < 0.5 else -1.0)
	girate.append(g)
	ascolta_a = _t + _caso.randf_range(20.0, 40.0)
	var a := Vector3(deg_to_rad(g), deg_to_rad(_caso.randf_range(-2.0, 1.5)), deg_to_rad(_caso.randf_range(-3.0, 3.0)))
	_testa_a(a, _caso.randf_range(0.7, 1.5))
	_tw_testa.tween_interval(_caso.randf_range(1.0, 2.8))
	_tw_testa.tween_property(scena.tentacoli, ^"testa", Vector3.ZERO, _caso.randf_range(1.8, 3.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _testa_a(a: Vector3, secondi: float) -> void:
	if scena.tentacoli == null:
		return
	if _tw_testa:
		_tw_testa.kill()
	_tw_testa = create_tween()
	_tw_testa.tween_property(scena.tentacoli, ^"testa", a, secondi).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# --- L'alba ------------------------------------------------------------------------------------------

func _alba(vecchie: Array) -> void:
	scena.regia.marea = false
	scena.statua.visible = false
	scena.regia.livello = 1.24
	scena.luce.lontana = true
	scena.calma = 0.3
	# niente emergenza e niente filo rosa sulla linea: lei non c'è
	for v: LuceEmergenza in vecchie:
		v.modalita = LuceEmergenza.Modalita.SPENTA
	scena.filo(Vector3(0.10, 0.34, 0.36))
	if scena.tempesta:
		scena.tempesta.automatica = false
	var st := scena.acqua.style
	st.wave_strength_a *= 0.35
	st.wave_strength_b *= 0.35
	st.onde_forza *= 0.25
	cubo = (load(CUBO) as PackedScene).instantiate()
	cubo.name = "Cubo"
	add_child(cubo)
	cubo.global_position = Vector3(0.0, 1.15, 0.25)
	cubo.rotation.y = -0.12
	var ap := cubo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		for n: StringName in [&"seduto", &"seduto_vuoto", &"idle", &"fermo"]:
			if ap.has_animation(n):
				ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
				ap.play(n)
				break
	# è pastello e sta per conto suo: un po' di turchese, e il primo chiaro dalla cupola
	var l := OmniLight3D.new()
	l.name = "LuceDelCubo"
	l.light_color = Color(0.36, 0.92, 0.94)
	l.light_energy = 1.5
	l.omni_range = 3.0
	l.light_volumetric_fog_energy = 0.4
	add_child(l)
	l.global_position = Vector3(0.9, 2.5, 1.5)
	# fuori ha smesso: un filo di chiaro sull'orizzonte, oltre la cupola
	if scena.tempesta and scena.tempesta.cielo:
		scena.tempesta.cielo.set_shader_parameter(&"colore_orizzonte", Color(0.34, 0.25, 0.24))
		scena.tempesta.cielo.set_shader_parameter(&"colore_alto", Color(0.05, 0.075, 0.13))
	var chiaro := SpotLight3D.new()
	chiaro.name = "PrimoChiaro"
	chiaro.light_color = Color(1.0, 0.80, 0.66)
	chiaro.light_energy = 26.0
	chiaro.spot_range = 18.0
	chiaro.spot_angle = 11.0
	chiaro.light_volumetric_fog_energy = 1.6
	chiaro.shadow_enabled = true
	add_child(chiaro)
	chiaro.look_at_from_position(Vector3(5.5, 12.0, -7.5), Vector3(0, 1.8, 0.2), Vector3.UP)


# --- La notte ----------------------------------------------------------------------------------------

## Le lampadine rosse in più, e chi le spegne. [param vecchie]: le due di sempre.
func notte(vecchie: Array) -> void:
	_notte = true
	for v: LuceEmergenza in vecchie:
		rosse.append(v)
	for p: Vector2 in LAMPADINE:
		var l := LuceEmergenza.new()
		l.name = "Lampadina%d" % rosse.size()
		l.ombre = false
		l.portata = 6.0
		l.energia = 1.6
		l.energia_nebbia = 1.0
		add_child(l)
		var t := scena.sfondo.sul_muro(p.x, p.y)
		l.global_transform = Transform3D(t.basis * Basis(Vector3.RIGHT, PI * 0.5), t.origin)
		rosse.append(l)
	# da sinistra a destra, come chi passa
	rosse.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)


func _process(delta: float) -> void:
	_t += delta
	if visita == &"ritorno" and spalle >= 1.0 and _t >= ascolta_a:
		_ascolta()
	if scena.di_spalle and _bordo:
		var p := posto()
		var avanti := -p.basis.z.rotated(Vector3.UP, -PI * spalle)
		var testa := p.origin + Vector3.UP * 3.95
		_bordo.look_at_from_position(testa + avanti * 1.3 + Vector3.UP * 1.1, testa, Vector3.UP)
		_fondo.global_position = testa - avanti * 0.55 + Vector3.DOWN * 0.75
	if not _notte or spente >= rosse.size():
		return
	var quando := T_PRIMA + spente * T_PASSO
	var l := rosse[spente]
	if _t > quando - 2.2 and not scena.regia.al_vetro():
		# la sua luce ci va sotto, poi lo sfarfallio, poi niente
		scena.luce.cerca(Vector3(clampf(l.global_position.x * 0.45, -3.4, 2.2), 0.0, -4.5))
	if _t > quando - 0.45:
		l.fattore = 0.15 if fmod(_t * 11.0, 1.0) < 0.45 else 1.0
	if _t >= quando:
		l.modalita = LuceEmergenza.Modalita.SPENTA
		spente += 1
		scena.suona(&"neon_clic", -10.0)
