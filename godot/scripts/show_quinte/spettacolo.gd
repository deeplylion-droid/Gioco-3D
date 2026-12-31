class_name SpettacoloOmbre
extends Node3D
## Il teatro d'ombre: 92 secondi, dietro il telo. I cartoni sono la lastra ([LastraOmbre]), la luce e l'ombra di lei sono
## vere. Poi «Due ombre»: il faro si accende alle spalle di chi guarda. Non blocca mai la camera; tenendo premuto «salta» va
## agli ultimi dieci secondi.

signal finito

const DURA := 92.0
const SALTA_A := 80.0
const DUE_OMBRE := 20.0
## Mi Sol Do Si La Sol: la prima battuta della sigla, una nota per nastro.
const NOTE := [329.63, 392.0, 523.25, 493.88, 440.0, 392.0]

var teatro: TeatroOmbre
var regola: OmbraEsca
var lastra: LastraOmbre
var vista: SubViewport
var in_corso := false
var due_ombre := false
var t := 0.0
var _nota := 0
var _salta := 0.0
var _calda: SpotLight3D
var _rosa: OmniLight3D
var _carillon: AudioStreamPlayer3D
var _ventola: AudioStreamPlayer3D
var _colpi := {}


func prepara(te: TeatroOmbre, re: OmbraEsca) -> void:
	teatro = te
	regola = re
	vista = SubViewport.new()
	vista.name = "Lastra"
	vista.size = Vector2i(1680, 620)
	vista.disable_3d = true
	vista.msaa_2d = Viewport.MSAA_4X
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vista)
	lastra = LastraOmbre.new()
	vista.add_child(lastra)
	var g := Node3D.new()
	g.name = "LuciSpettacolo"
	add_child(g)
	_calda = SpotLight3D.new()
	_calda.name = "LavagnaLuminosa"
	_calda.position = LeiOmbra.LAMPADA
	_calda.rotation = Vector3(0.10, PI, 0)
	_calda.light_color = Color(1.0, 0.86, 0.64)
	_calda.light_energy = 0.0
	_calda.spot_range = 20.0
	_calda.spot_angle = 60.0
	_calda.spot_attenuation = 0.7
	_calda.spot_angle_attenuation = 0.35
	_calda.light_size = 0.03
	_calda.light_volumetric_fog_energy = 0.0
	_calda.shadow_enabled = true
	_calda.shadow_bias = 0.04
	_calda.light_cull_mask = TeloOmbre.STRATO_TELO   # strati: fuori scena (il nodo è appena nato)
	_calda.visible = false
	_calda.set_meta(&"risveglio_ignora", true)
	_calda.set_meta("grafica_priorita_ombra", 0)
	g.add_child(_calda)
	_rosa = OmniLight3D.new()
	_rosa.name = "RosaDalCanale"
	_rosa.position = Vector3(0, -0.3, -3.6)
	_rosa.light_color = LeiOmbra.ROSA
	# (prende l'acqua e le assi, non la stoffa: sul telo una luce sola, e un colore per scena)
	_rosa.light_cull_mask = 0xFFFFF & ~TeloOmbre.STRATO_TELO   # strati: fuori scena (il nodo è appena nato)
	_rosa.omni_range = 5.0
	_rosa.light_energy = 0.0
	_rosa.visible = false
	_rosa.set_meta(&"risveglio_ignora", true)
	g.add_child(_rosa)
	_carillon = SuoniShow.continuo(self, "carillon_manovella")
	if _carillon:
		_carillon.position = TeatroOmbre.FARO + Vector3(0, 0.5, 0.6)
	_ventola = SuoniShow.continuo(self, "ventola_loop")
	if _ventola:
		_ventola.position = LeiOmbra.LAMPADA


func comincia(da := 0.0) -> void:
	if in_corso:
		return
	in_corso = true
	t = da
	_nota = 0
	_colpi.clear()
	Regista.copione(&"teatro_ombre", true)
	lastra.ritorni = mini(GameState.morti_totali, 4)
	lastra.modo = &"spettacolo"
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	teatro.telo.usa_lastra(vista.get_texture(), 1.0)
	_calda.visible = true
	if _carillon:
		_carillon.play()
	if _ventola:
		_ventola.play()
	teatro.accendi_lampadine(-1, -1, 0.0, 0.0)
	# (il campo si stringe piano: 62 gradi, poi 52)
	RegiaCamera.campo(&"teatro_ombre", -10.0, 7.0)
	_lancia(true)


## Durante lo spettacolo la lancia sta appesa: davanti al telo non c'è niente di tuo.
func _lancia(giu: bool) -> void:
	var p := GameState.player
	var c := Corpo.di(p) if p and is_instance_valid(p) else null
	if c:
		c.lancia(Corpo.Lancia.APPESA if giu else Corpo.Lancia.AUTO)


## Una volta sola quando il tempo passa [param quando].
func _ora(quando: float, prima: float) -> bool:
	return prima < quando and t >= quando


func _process(delta: float) -> void:
	if not in_corso:
		return
	if Input.is_action_pressed(&"skip") and t < SALTA_A and GameState.morti_totali > 0:
		_salta += delta
		if _salta > 1.0:
			t = SALTA_A
			_nota = 6
			_salta = 0.0
			regola.lei.vieni(0.0, 0.2)
			regola.lei.anima("abbraccio", 0.0)
	else:
		_salta = 0.0
	var prima := t
	t += delta
	lastra.t = t
	lastra.rollio = deg_to_rad(Nave.gradi) * 0.8
	_giri()
	_lei(prima)
	# la messa a fuoco: da ventiquattro punti a uno e mezzo, girando la rotella
	var fuoco := 1.0 - smoothstep(1.2, 3.4, t)
	teatro.telo.parametro(&"sfocato", 1.4 + 23.0 * fuoco * (0.75 + 0.25 * sin(t * 5.5)))
	var piena := smoothstep(0.0, 0.9, t) * (1.0 - smoothstep(88.0, 91.6, t))
	_calda.light_energy = 17.0 * piena * (0.96 + 0.04 * sin(t * 31.0))
	var tinta := Color(1.0, 0.84, 0.58).lerp(Color(0.32, 0.50, 1.0), smoothstep(31.0, 35.0, t) * 0.9).lerp(Color(0.95, 0.42, 0.70), smoothstep(50.0, 54.0, t) * 0.8)
	# (un telo di otto metri acceso si sente in tutta la sala: le file, i muri e l'acqua prendono il colore della scena)
	teatro.telo.rimanda(&"lavagna", tinta, 4.0 * piena)
	if _ora(DURA, prima):
		_fine_spettacolo()


## Il carillon è la manovella: gira, perde colpi, rallenta, e si ferma una nota prima della fine.
func _giri() -> void:
	if _carillon == null:
		return
	var g := smoothstep(3.0, 8.0, t)
	if t > 22.0:
		g *= 1.0 - 0.35 * smoothstep(22.0, 33.0, t) * (0.5 + 0.5 * sin(t * 4.0))
	g *= 1.0 - smoothstep(33.0, 34.5, t)
	if t > 88.0:
		g = 0.65 * (1.0 - smoothstep(88.0, 91.8, t))
	_carillon.pitch_scale = maxf(0.35 + 0.65 * g, 0.05)
	_carillon.volume_db = linear_to_db(maxf(g, 0.0001)) - 3.0
	if _ventola:
		_ventola.volume_db = -14.0 if t < 91.0 else -60.0


func _lei(prima: float) -> void:
	var l := regola.lei
	if _ora(25.0, prima) or _ora(28.6, prima):
		SuoniShow.suona(self, "lamiera_tuono", teatro.to_global(LeiOmbra.LAMPADA), -2.0)
	if _ora(43.0, prima):
		SuoniShow.suona(self, "tosse", teatro.to_global(LeiOmbra.LAMPADA + Vector3(1.0, 0, 0)), -8.0)
	# dal bordo di sotto filtra rosa: non è la lampada
	var rosa := smoothstep(49.5, 53.0, t) * (1.0 - smoothstep(88.0, 91.0, t))
	_rosa.visible = rosa > 0.01
	_rosa.light_energy = 1.5 * rosa * (0.8 + 0.2 * sin(t * 2.1))
	if _ora(50.4, prima):
		l.solo_ombra_calda = true
		l.altezza_fissa = -0.75
		l.anima("abbraccio", 0.0)
		l.vieni(0.0, 3.4)
	if _nota < 6 and t >= 56.0 + _nota * 2.0:
		SuoniShow.suona(self, "nota_carillon", teatro.to_global(Vector3(0, 2, TeatroOmbre.TELO_Z)), 0.0, NOTE[_nota] / 440.0)
		_nota += 1
	if _ora(69.0, prima):
		SuoniShow.suona(self, "nota_carillon", teatro.to_global(Vector3(0, 2, TeatroOmbre.TELO_Z)), -2.0, 0.5)
	if _ora(82.3, prima):
		l.anima("tirata", 0.2)
	# mentre la mano piccola tira, la stoffa viene dietro
	var tira := smoothstep(82.4, 83.0, t) * (1.0 - smoothstep(85.3, 85.8, t))
	teatro.telo.parametro(&"strappo", Vector3(11.6, 3.1, tira * (0.6 + 0.4 * absf(sin((t - 82.4) * 5.0)))))
	var gonfia := smoothstep(84.2, 86.0, t) * (1.0 - smoothstep(90.5, 91.5, t))
	if gonfia > 0.01:
		var p := teatro.telo.global_position
		teatro.telo.premi(TeloOmbre.mano(p + Vector3(-1.15, 2.1, 0), 0.17 * gonfia, 0.35, 1.25)
				+ TeloOmbre.mano(p + Vector3(1.15, 2.1, 0), 0.17 * gonfia, -0.35, 1.25))
	# il disco rosa: l'occhio, a un palmo dalla stoffa, girato verso di te
	lastra.occhio = smoothstep(86.6, 88.2, t) * (1.0 - smoothstep(91.2, 91.8, t))


func _fine_spettacolo() -> void:
	in_corso = false
	_calda.visible = false
	_calda.light_energy = 0.0
	_rosa.visible = false
	teatro.telo.rimanda(&"lavagna", Color.WHITE, 0.0)
	_lancia(false)
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	lastra.modo = &"vuota"
	lastra.occhio = 0.0
	teatro.telo.usa_lastra(null, 0.0)
	teatro.telo.premi([])
	var l := regola.lei
	l.vattene(0.05)
	l.solo_ombra_calda = false
	l.altezza_fissa = NAN
	if _carillon:
		_carillon.stop()
	if _ventola:
		_ventola.stop()
	RegiaCamera.campo(&"teatro_ombre", 0.0, 5.0)
	SuoniShow.suona(self, "pioggia_applauso", teatro.to_global(Vector3(0, 7, 5)), -4.0)
	await get_tree().create_timer(3.2, false).timeout
	if not is_inside_tree() or GameState.is_dying:
		return
	due_ombre = true
	regola.due_ombre()
	await get_tree().create_timer(DUE_OMBRE, false).timeout
	if not is_inside_tree():
		return
	due_ombre = false
	Regista.copione(&"teatro_ombre", false)
	finito.emit()
