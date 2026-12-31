class_name DeathSequence
extends CanvasLayer
## Sequenza di morte. Nessuna parola a schermo, mai. Si salta tenendo premuto "skip" (Spazio, E o Invio; A sul joypad) per
## [member hold_to_skip] secondi: l'anello si vede solo mentre lo tieni. Alla fine emette [signal finished]: GameState ricarica il
## livello dall'ultimo checkpoint e poi chiama fade_in().
## - Se ti prende lei (causa &"medusa", con la medusa nel gruppo "medusa_che_prende"): la camera
##   viene tirata verso il suo viso mentre la fauce si apre e l'occhio si riempie di vene (lo fa
##   la medusa, MedusaStatue.attacca()), lampo rosso al morso, poi nero; sopra, il jumpscare
##   (JumpscareGlitch: glitch dello schermo, scosse, il suo urlo).
## - Chi cade nella torre: buio di colpo, l'acqua addosso ([constant DURATA_CADUTA] s).
## - Le altre cause: la camera cade, lampo rosso, poi nero.
##
## «Ti rimette a posto» (reparto regista, GameState.morte_varia): non si muore. Dopo il morso il nero sono le tue palpebre
## chiuse ([Palpebre]): fuori c'è lei che ti culla e canta, finché il livello non è pronto. Poi uno strappo di cerotto, gli
## occhi si aprono da terra ([TiRimetteAPosto]) e i piedini scappano. La seconda volta di fila la presa è breve; dalla terza
## non urla più, ti stringe e basta ([method GameState.presa_dolce]). La ripartenza da terra c'è solo la prima volta a ogni
## checkpoint, e mai con lei addosso: le attese non si allungano.

signal finished(skipped: bool)

## Durata della sequenza se non viene saltata (s).
## (Con lei: il morso, le palpebre che si chiudono a 2 s, la ninna nanna. Il livello si ricarica da qui, mentre canta: prima
## si aspettavano 5 s di nero e solo dopo si cominciava a caricare.)
@export var duration := 2.7
## Secondi da tenere premuto per saltarla.
@export var hold_to_skip := 0.4
## Durata della dissolvenza dal nero dopo la ripartenza (s).
@export var fade_in_time := 0.6

## Causa della morte (per scegliere in futuro la scena giusta).
var cause: StringName = &"generico"
## Dalla seconda morte di fila allo stesso checkpoint (GameState.morti_al_checkpoint) la scena dura [constant DURATA_BREVE]
## s: la presa com'è fino al morso (1 s, a tempo con il suono "morso" e la fauce, Audio.MORSO_COLPO), poi subito nero
## (ripartenze, parte B). La prima resta intera.
var breve := false
const DURATA_BREVE := 1.1
## Chi cade: niente da vedere dopo il nero, si riparte presto (prima 5 s, con una scritta provvisoria).
const DURATA_CADUTA := 1.7
## Vero: la presa e la caduta della 0.6.1 (dieci raffiche, tremito, camera che crolla).
static var presa_061 := false
const DURATA_DOLCE := 1.7
## Quando comincia a cantare (s), secondo la presa.
const CANTA_DOPO := {"intera": 2.0, "breve": 1.05, "dolce": 0.25}
## A occhi chiusi, col livello pronto: il tempo di sentire il cerotto (la prima volta a un checkpoint).
const CEROTTO_PRIMA := 0.95
## Il risveglio da terra anche nelle prove automatiche (di serie no: toglie i comandi per due secondi).
static var risveglio_nei_test := false
static var _in_corso: DeathSequence
var elapsed := 0.0
var hold := 0.0

var _done := false
var _fading_in := false
var _flash: ColorRect
var _black: ColorRect
var _anello: Control
# Lei che ti prende, e da dove partiva la camera.
var _lei: Node3D
var _camera_da := Transform3D.IDENTITY
var _ripresa: Ripresa
var _fatti := {}
var dolce := false
var _palpebre: Palpebre
var _ninna: Node
var _cantato := false
## «La visita» (causa &"medusa_sotto", le pozze): camera, set e suono sono suoi; qui il nero, le palpebre e il salto.
var _visita: MorteVisita


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_flash = _rect(Color(0.6, 0.0, 0.0, 0.0))
	_black = _rect(Color(0, 0, 0, 0))
	if cause == &"caduta":
		duration = minf(duration, DURATA_CADUTA)
	if breve:
		duration = DURATA_BREVE
	dolce = GameState.presa_dolce()
	if dolce:
		duration = DURATA_DOLCE
	_in_corso = self
	if GameState.morte_varia and cause in [&"medusa", &"caduta", &"medusa_sotto"]:
		_palpebre = Palpebre.new()
		add_child(_palpebre)
		if cause == &"caduta":
			_palpebre.colore(Palpebre.ACQUA)
			if presa_061:
				_suono_acqua()
	if cause == &"medusa":
		_lei = get_tree().get_first_node_in_group(&"medusa_che_prende") as Node3D
		# (dalla terza volta di fila la presa dolce, qui sotto: niente lezione, ti stringe e basta)
		var presa := MorteLei.scegli(_lei) if _lei and not dolce else &"fauce"
		if presa != &"fauce":
			_comincia_presa(presa)
			return
		# Il jumpscare: glitch, scosse e il suo urlo (addons/grafica/jumpscare_glitch.gd).
		if not dolce:
			var g := JumpscareGlitch.new()
			if GameState.morte_varia and GameState.morti_totali > 1:
				g.seme = Regista.caso(&"morte_%d" % GameState.morti_totali).randi() & 0xffffff
				g.sposta = 0.07
				g.urlo_db = -3.0 * mini(GameState.morti_al_checkpoint - 1, 3)
			add_child(g)
	elif cause == &"medusa_sotto":
		for n in get_tree().get_nodes_in_group(AcquaDiLei.GRUPPO):
			if n is AcquaDiLei and (n as AcquaDiLei).fase == AcquaDiLei.Fase.PRESA:
				_visita = MorteVisita.comincia(self, n, breve, dolce)
		if not breve and not dolce and _visita:
			duration = MorteVisita.DURATA
	var p := RegiaCamera.giocatore()
	if p:
		_camera_da = p.camera.global_transform
	_crea_anello()


func _crea_anello() -> void:
	_anello = Control.new()
	_anello.name = "Anello"
	_anello.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_anello.offset_left = -88
	_anello.offset_top = -88
	_anello.offset_right = -48
	_anello.offset_bottom = -48
	_anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anello.visible = false
	_anello.draw.connect(_disegna_anello)
	add_child(_anello)


## La caduta l'hai fatta: del suono resta l'acqua.
func _suono_acqua() -> void:
	var acqua := Audio.suona(&"caduta_vuoto")
	if acqua and acqua.get(&"playing"):
		acqua.call(&"seek", 1.06)


## Quando si chiudono gli occhi di chi cade: dopo che l'acqua gli ha coperto quello di sotto (_animate_camera).
const OCCHI_CADUTA := 1.05


## L'anello dello spot, uguale.
func _disegna_anello() -> void:
	var c := _anello.size * 0.5
	var r := minf(c.x, c.y) - 3.0
	_anello.draw_arc(c, r, 0.0, TAU, 48, Color(0.910, 0.875, 0.784, 0.25), 3.0, true)
	_anello.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(hold / hold_to_skip, 0.0, 1.0), 48, Color(0.910, 0.875, 0.784, 0.9), 3.0, true)


## La presa che dice l'errore (MorteLei): niente glitch, niente lampo. Il nero e la ninna nanna restano di questa scena.
var _presa: MorteLei


func _comincia_presa(quale: StringName) -> void:
	_presa = MorteLei.new()
	add_child(_presa)
	duration = MorteLei.PRESE[quale][0]
	if breve:
		elapsed = MorteLei.PRESE[quale][3]
	var p := RegiaCamera.giocatore()
	if p:
		_camera_da = p.camera.global_transform
	_crea_anello()
	var specchio := AcquaDiLei.chi_la_usa()
	_presa.comincia(_lei as MedusaAffacciata, _camera_da, quale, specchio.pelo_a(specchio._punto) if specchio and specchio._punto else NAN)


func _process(delta: float) -> void:
	if _sveglia:
		return
	if _fading_in:
		_black.color.a = move_toward(_black.color.a, 0.0, delta / maxf(fade_in_time, 0.01))
		if _black.color.a <= 0.0:
			queue_free()
		return
	if _done:
		return
	elapsed += delta
	_culla()
	if _visita and is_instance_valid(_visita):
		_flash.color.a = 0.0
		_black.color.a = _visita.nero
	elif cause == &"caduta" and GameState.morte_varia and presa_061:
		_black.color.a = smoothstep(0.0, 0.12, elapsed)
	elif dolce:
		_black.color.a = 0.0          # si chiudono gli occhi, piano
		if _lei and is_instance_valid(_lei):
			_camera_medusa()
	elif _presa:
		if is_instance_valid(_lei) and RegiaCamera.giocatore():
			RegiaCamera.scena(&"morte", _presa.passo(elapsed))
		_black.color.a = _presa.nero(elapsed)
	elif _lei and is_instance_valid(_lei):
		# Il morso dopo un attimo: lampo, poi nero.
		var lampo := clampf(1.0 - absf(elapsed - 1.0) / 0.35, 0.0, 1.0) * 0.6
		if not presa_061:
			# (il rosso scatta col morso, non prima: fino a lì c'è la sua iride)
			lampo = 0.4 * clampf(1.0 - (elapsed - 1.0) / 0.22, 0.0, 1.0) if elapsed >= 1.0 else 0.0
		_flash.color.a = 0.0 if Grafica.valore("riduci_lampi") else lampo
		_black.color.a = smoothstep(1.0, 1.08, elapsed) if breve else smoothstep(1.1, 2.0, elapsed)
		_camera_medusa()
	else:
		_flash.color.a = clampf(1.0 - elapsed / 0.8, 0.0, 1.0) * 0.55 if presa_061 else 0.0
		_black.color.a = smoothstep(0.5, 1.05, elapsed) if breve else smoothstep(1.0, 1.4, elapsed)
		_animate_camera()
	if Input.is_action_pressed(&"skip"):
		hold += delta
	else:
		hold = maxf(0.0, hold - delta * 2.0)
	_anello.visible = hold > 0.0
	_anello.queue_redraw()
	if hold >= hold_to_skip:
		_finish(true)
	elif elapsed >= duration:
		_finish(false)


## Salta subito alla fine (per test e debug).
func skip() -> void:
	if not _done:
		_finish(true)


## Vero mentre si aspetta il livello a occhi chiusi, con lei che canta: niente «Caricamento…».
static func culla() -> bool:
	return is_instance_valid(_in_corso) and _in_corso._palpebre != null and _in_corso._done


## Il nero dopo la presa: le palpebre si chiudono, la sua luce passa attraverso, e canta.
func _culla() -> void:
	if _palpebre == null:
		return
	if cause == &"caduta":
		if elapsed > (0.12 if presa_061 else (0.75 if breve else OCCHI_CADUTA)) and not _palpebre.visible:
			_palpebre.chiudi()
			_palpebre.luce = 0.5
			_palpebre.luce_passo = 0.3
		return
	var quando: float = CANTA_DOPO["dolce" if dolce else ("breve" if breve else "intera")]
	if _visita:
		quando = MorteVisita.CANTA["dolce" if dolce else ("breve" if breve else "intera")]
	elif _presa:
		quando = MorteLei.PRESE[_presa.quale][1]      # (quando comincia il suo nero)
	if elapsed >= quando and not _cantato:
		_canta()
		if dolce:
			_palpebre.chiudi(1.0)
			_palpebre.luce = 0.35
		else:
			_palpebre.chiudi()
		_anello.visible = false
		_palpebre.luce_passo = 0.7
		_palpebre.luce_meta = 1.0


func _canta() -> void:
	_cantato = true
	# (l'ultima nota mezzo tono sopra, finché non gliela insegni tu nella vasca dello show: poi la canta giusta)
	_ninna = Audio.suona(&"ninna_nanna_giusta" if Regista.visto(&"ultima_nota") else &"ninna_nanna")


## Il livello è pronto e il giocatore è al suo posto: uno strappo di cerotto, e si aprono gli occhi.
var _sveglia := false


func _svegliati() -> void:
	_sveglia = true
	_done = true
	_black.color.a = 0.0
	_anello.visible = false
	_palpebre.chiudi()
	# (due passi di fisica: i corpi del livello nuovo, per sapere dove sono pavimento, muri e acqua)
	for i in 2:
		if is_inside_tree():
			await get_tree().physics_frame
	var p := GameState.player
	if p == null or not is_instance_valid(p) or not is_inside_tree():
		queue_free()
		return
	# (preso nelle pozze: le prime tre volte non ti rimette dov'eri, ti ricovera; RicoveroInfermeria, squadra infermeria)
	var letto := RicoveroInfermeria.pronto(cause)
	if letto:
		Cerotti.aggiorna_tutti()
		if is_instance_valid(_ninna):
			Audio.dissolvi(_ninna, 1.4)
		await letto.sveglia(_palpebre)
		queue_free()
		return
	var tracce := TiRimetteAPosto.prepara(p, cause != &"caduta")
	Cerotti.aggiorna_tutti()
	var da_terra := GameState.morti_al_checkpoint <= 1 and not Regista.lei_comanda() and p.is_on_floor() and not p.is_in_water()
	Audio.suona(&"cerotto_strappo")
	if is_instance_valid(_ninna):
		Audio.dissolvi(_ninna, 1.1 if da_terra else 0.6)
	if da_terra:
		var lento := GameState.morti_totali <= 1
		_palpebre.luce_meta = 0.25
		_palpebre.luce_passo = 0.6
		tracce.alzati(lento, CEROTTO_PRIMA)
		await get_tree().create_timer(CEROTTO_PRIMA, false).timeout
		_palpebre.apri(1.15 if lento else 0.8, true)
	else:
		_palpebre.apri(0.55)
	while is_inside_tree() and _palpebre.visible:
		await get_tree().process_frame
	queue_free()


## Dissolvenza dal nero dopo la ripartenza, poi la sequenza si chiude.
func fade_in() -> void:
	if _palpebre and (risveglio_nei_test or not Game.is_automated()):
		_svegliati()
		return
	if _palpebre:
		_palpebre.visible = false
		if is_instance_valid(_ninna):
			Audio.dissolvi(_ninna, 0.6)
		Cerotti.aggiorna_tutti()
	_done = true
	_fading_in = true
	_black.color.a = 1.0
	_anello.visible = false


func _finish(skipped: bool) -> void:
	_done = true
	_black.color.a = 1.0
	_flash.color.a = 0.0
	if _palpebre and cause != &"caduta":
		if not _cantato:
			_canta()          # (saltata: la ninna nanna c'è lo stesso, per il tempo che serve al livello)
		_palpebre.chiudi()
		_palpebre.luce_meta = 1.0
	_anello.visible = false
	finished.emit(skipped)


## Lei ti prende: la camera va davanti al suo viso, poi la fauce. La muove RegiaCamera (scena «morte»), che la ridà da sé
## alla ripartenza.
func _camera_medusa() -> void:
	if RegiaCamera.giocatore() == null:
		return
	if _lei.has_meta(&"camera_morte"):
		# (le pozze, modo MANO: ti trascina. La camera cade verso il grigliato accanto alla caviglia, poi è tirata fino al
		# bordo della pozza, sopra il pelo, e guarda il braccio che rientra; AcquaDiLei.camera_morte_mano)
		var cm: Array = _lei.get_meta(&"camera_morte")
		var caduta: Vector3 = cm[0]
		var arrivo_m: Vector3 = cm[1]
		var bersaglio: Vector3 = cm[2]
		var k1 := smoothstep(0.0, 0.35, elapsed)          # cade
		var k2 := smoothstep(0.3, 0.95, elapsed)          # trascinata
		var pos_m := _camera_da.origin.lerp(caduta, k1).lerp(arrivo_m, k2)
		# (trascinata passa alta sopra le braccia e i tentacoli stesi sul grigliato, e scende al pelo solo alla fine)
		pos_m.y += 0.35 * sin(PI * k2) * (1.0 - smoothstep(0.75, 0.95, elapsed) * 0.0)
		# (strattoni mentre è trascinata)
		var strappo := Vector3(0.0, 0.03 * sin(elapsed * 31.0), 0.0) * k2 * (1.0 - k2) * 4.0
		var giu := Vector3(-_camera_da.basis.z.x, -1.6, -_camera_da.basis.z.z).normalized()   # cadendo guarda a terra
		# (si gira presto verso la pozza: a 0,7 s guarda già il liquido, la mano e il braccio sono di lato)
		var kd := smoothstep(0.25, 0.6, elapsed)
		var dir := (-_camera_da.basis.z).slerp(giu, k1 * (1.0 - kd)).slerp((bersaglio - pos_m).normalized(), kd).normalized()
		if absf(dir.y) > 0.99:
			dir = (dir + Vector3(0.0, 0.0, 0.05)).normalized()
		RegiaCamera.scena(&"morte", Transform3D(Basis.looking_at(dir, Vector3.UP), pos_m + strappo))
		return
	var viso: Vector3 = _lei.call(&"get_eye_position") if _lei.has_method(&"get_eye_position") else _lei.global_position + Vector3.UP * 1.6
	var bocca := viso + Vector3.DOWN * 0.22
	var verso := _camera_da.origin - bocca
	verso.y = maxf(verso.y, 0.0)
	var arrivo := bocca + verso.normalized() * 0.6
	if presa_061:
		var t := smoothstep(0.0, 0.95, elapsed)
		var pos := _camera_da.origin.lerp(arrivo, t)
		var tremito := Vector3(sin(elapsed * 53.0), sin(elapsed * 47.0 + 1.3), 0.0) * 0.012 * t
		if pos.distance_to(bocca) > 0.05:
			RegiaCamera.scena(&"morte", Ripresa.posa(pos + tremito, bocca))
		return
	# È lei che ti gira il viso: prima un colpo solo, poi piano, come a un bambino, finché sei davanti alla sua iride;
	# un decimo di fotografia; il morso, a tempo col suono (Audio.MORSO_COLPO, 1 s) e con la fauce.
	var piano := smoothstep(0.10, 0.90, elapsed)
	# (la presa dolce si ferma qui: niente morso, si chiudono gli occhi)
	var morso := 0.0 if dolce else clampf((elapsed - 1.0) / 0.05, 0.0, 1.0)
	var guardavo := _camera_da.origin - _camera_da.basis.z * maxf(_camera_da.origin.distance_to(viso), 0.5)
	var dove := guardavo.lerp(viso, piano).lerp(bocca, morso)
	var posa_ora := _camera_da.origin.lerp(arrivo, piano).lerp(bocca + verso.normalized() * 0.46, morso)
	var campo := lerpf(lerpf(float(Grafica.valore("fov")), 46.0, piano), 84.0, morso)
	# (la testa si piega un poco dalla parte delle sue dita, e si raddrizza al morso)
	RegiaCamera.scena(&"morte", Ripresa.posa(posa_ora, dove, 7.0 * piano * (1.0 - morso)), campo)
	RegiaCamera.fuoco(maxf(posa_ora.distance_to(viso), 0.2), piano * (1.0 - morso), 0.0)
	_a_tempo(0.0, func(): RegiaCamera.colpo(_nella_camera(viso), 1.5 if dolce else 4.0, 3.0 if dolce else 9.0))
	_a_tempo(0.1, func():
		Lente.condensa(0.45, Vector2.DOWN, 0.8, Color(1.0, 0.45, 0.75) * 0.6)
		Lente.lati(0.9, 0.6)
		Pupilla.ferisci(0.7))
	if dolce:
		return
	_a_tempo(1.0, func():
		Lente.condensa(0.0, Vector2.DOWN, 0.0)
		Lente.lati(0.0)
		RegiaCamera.scia(1.0, 0.0))
	_a_tempo(1.05, func(): Lente.pelo(1.0, Vector2.UP, 0.5, Color(0.62, 0.22, 0.42)))


## Chi cade muore come si è svegliato: un colpo, l'orizzonte che va giù di lato, e l'acqua che copre l'occhio.
func _animate_camera() -> void:
	if presa_061:
		var t := smoothstep(0.0, 1.1, elapsed)
		RegiaCamera.scena(&"morte", _camera_da * Transform3D(Basis.from_euler(Vector3(0.25 * t, 0.0, 1.2 * t)), Vector3(0.0, -1.15 * t, 0.0)))
		return
	if _ripresa == null:
		var avanti := (-_camera_da.basis.z * Vector3(1, 0, 1)).normalized()
		if avanti.length_squared() < 0.5:
			avanti = Vector3.FORWARD
		var o := _camera_da.origin
		var campo := float(Grafica.valore("fov"))
		_ripresa = Ripresa.da([
			{"t": 0.0, "pos": o, "guarda": o - _camera_da.basis.z * 3.0, "campo": campo},
			{"t": 0.42, "pos": o + avanti * 0.25 + Vector3.DOWN * 1.42, "guarda": o + avanti * 3.0 + Vector3.DOWN * 1.35, "rollio": 78.0, "curva": &"cade"},
			{"t": 0.60, "pos": o + avanti * 0.28 + Vector3.DOWN * 1.40, "rollio": 72.0, "curva": &"svelta"},
			{"t": 0.95, "pos": o + avanti * 0.28 + Vector3.DOWN * 1.43, "rollio": 78.0}])
	_ripresa.applica(&"morte", elapsed)
	_a_tempo(0.0, func(): RegiaCamera.scia(1.0, 0.0))
	_a_tempo(0.42, func():
		if _palpebre:
			_suono_acqua()
		RegiaCamera.colpo(Vector3.UP, 2.5, 4.0)
		RegiaCamera.scia(0.0, 0.1))
	_a_tempo(0.55, func(): Lente.pelo(1.0, Vector2.RIGHT, 0.6))


## Una volta sola, quando la scena passa per [param t] secondi.
func _a_tempo(t: float, fai: Callable) -> void:
	if elapsed >= t and not _fatti.has(t):
		_fatti[t] = true
		fai.call()


## Il verso di un punto del mondo, nello spazio della camera (per RegiaCamera.colpo).
func _nella_camera(punto: Vector3) -> Vector3:
	return (_camera_da.affine_inverse() * punto).normalized()


func _rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r
