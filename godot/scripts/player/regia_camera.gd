class_name RegiaCamera
extends Node
## Il padrone della camera del giocatore: il SOLO che scrive posizione, rotazione e campo visivo di player.camera. Somma gli
## strati e ultimo, dopo tutti (process_priority 900), li mette sulla camera. Lo sguardo e il passo restano al giocatore
## (la testa, Head): qui si aggiunge soltanto. La crea Grafica, una per tutto il gioco.
##
##   RegiaCamera.colpo(Vector3.BACK, 0.6, 1.0)   un colpo con un verso (nello spazio della camera: BACK = verso chi guarda,
##                                               LEFT, UP...): gradi e centimetri. Attacca in un fotogramma, torna in 0,6 s.
##                                               Getto 0,6° · spinta sul petto 0° e 3 cm · onda d'uscita 1,6° e 3 cm ·
##                                               presa 4° e 9 cm · giunto del tubo 0° e 0,6 cm
##   RegiaCamera.campo(&"tubo", 14.0, 0.8)       gradi in più sul campo visivo, per nome, in tot secondi (0 gradi: via)
##   RegiaCamera.onda(0.8, 4.0)                  l'orizzonte pende e torna: solo le due onde grandi
##   RegiaCamera.scena(&"presa", posa, 46.0)     una scena prende la camera: posa nel mondo e campo. Si richiama a ogni
##                                               fotogramma; il peso sale da 0 a 1 in [param secondi]
##   RegiaCamera.lascia(&"presa", 0.4)           la ridà al giocatore, senza stacco
##   RegiaCamera.fuoco(0.5, 1.0, 0.3)            il fuoco a mezzo metro (solo nelle scene); fuoco_via(0.3) lo toglie
##   RegiaCamera.scia(1.0, 0.5)                  le pareti si sciolgono ai lati: nei tubi, nella presa, nella caduta. 0: via
##   RegiaCamera.ferma(0.5)                      una fotografia: colpi e campo si congelano per mezzo secondo
##   RegiaCamera.azzera()                        tutto a posto, subito (lo fa da sé a ogni ripartenza)
##
## Mai un tremito continuo: un seno a regime è un ronzio, e l'autore l'ha bocciato. La nave non fa rollare la camera.
## Chi ha spento «Oscillazione della camera» non riceve colpi né onde; le scene sì. «Movimento della testa» (Grafica,
## "movimento_testa", 0-1) li scala.

const PRIORITA := 900
const FREQUENZA := 7.0
const SMORZAMENTO := 0.45
## Fuori dalle scene il campo non cambia mai più in fretta di così (gradi al secondo)...
const CAMPO_AL_SECONDO := 4.0
## ...tranne nei tubi, che lo chiedono coi loro secondi.
const CAMPO_CORSA := 2.5
## Tetti: anche dieci colpi insieme non fanno di più.
const MAX_GRADI := 6.0
const MAX_METRI := 0.12

static var attiva: RegiaCamera
## Lo strato del corpo (squadra mani, CameraCorpo): partenza e arresto, passo di lato, il chinarsi dei gesti. Nello spazio
## della testa; si somma sotto i colpi.
static var corpo := Transform3D.IDENTITY
var _scritta := Transform3D.IDENTITY

var _rot := Vector3.ZERO        # i colpi: gradi (x su e giù, y di lato, z rollio) e velocità
var _rot_v := Vector3.ZERO
var _pos := Vector3.ZERO        # metri e velocità
var _pos_v := Vector3.ZERO
var _campi := {}                # nome -> [ora, vuole, gradi al secondo]
var _corsa := 0.0
var _onda := Vector3.ZERO       # gradi, durata, tempo
var _scene := {}                # nome -> {posa, campo, peso, vuole, passo}
var _congelata := 0.0
var _fuoco := {"d": 2.0, "ora": 0.0, "vuole": 0.0, "passo": 1.0}
var _messa := false             # abbiamo scritto noi sulla camera: quando non serve più si rimette dritta una volta
var _fuoco_messo := false
var _scia: SciaCamera
var _scia_ora := 0.0
var _scia_vuole := 0.0
var _scia_passo := 1.0


## Il giocatore nel livello, o null (una ripartenza lo libera: si guarda prima di usarlo).
static func giocatore() -> Player:
	var g: Variant = GameState.player
	if g == null or not is_instance_valid(g) or not (g as Node).is_inside_tree():
		return null
	return g as Player


static func colpo(verso: Vector3, gradi: float, cm: float) -> void:
	if attiva == null or verso.is_zero_approx():
		return
	var g := giocatore()
	if g and not g.head_bob_enabled:
		return
	var misura := float(Grafica.valore("movimento_testa"))
	gradi *= misura
	cm *= misura
	var v := verso.normalized()
	# spinta all'indietro o in giù: la testa alza il mento; di lato: si volta e si piega da quella parte
	var r := Vector3(v.z + v.y * 0.6, -v.x, -v.x * 0.5) * gradi
	attiva._rot = (attiva._rot + r).limit_length(MAX_GRADI)
	attiva._pos = (attiva._pos + v * cm * 0.01).limit_length(MAX_METRI)


static func campo(nome: StringName, gradi: float, secondi := 0.8) -> void:
	if attiva == null:
		return
	var c: Array = attiva._campi.get(nome, [0.0, 0.0, 0.0])
	c[1] = gradi
	c[2] = absf(gradi - float(c[0])) / maxf(secondi, 0.001)
	attiva._campi[nome] = c


static func onda(gradi: float, secondi := 4.0) -> void:
	if attiva:
		attiva._onda = Vector3(gradi * float(Grafica.valore("movimento_testa")), secondi, 0.0)


## [param campo_gradi] 0: resta quello del giocatore.
static func scena(nome: StringName, posa: Transform3D, campo_gradi := 0.0, secondi := 0.0) -> void:
	if attiva == null:
		return
	if not attiva._scene.has(nome):
		attiva._scene[nome] = {"peso": 0.0 if secondi > 0.0 else 1.0}
	var s: Dictionary = attiva._scene[nome]
	s["posa"] = posa
	s["campo"] = campo_gradi
	s["vuole"] = 1.0
	s["passo"] = 1.0 / maxf(secondi, 0.001)


static func lascia(nome: StringName, secondi := 0.4) -> void:
	if attiva == null or not attiva._scene.has(nome):
		return
	var s: Dictionary = attiva._scene[nome]
	s["vuole"] = 0.0
	s["passo"] = 1.0 / maxf(secondi, 0.001)
	if secondi <= 0.0:
		attiva._scene.erase(nome)


## Vero se una scena tiene la camera.
static func occupata() -> bool:
	return attiva != null and not attiva._scene.is_empty()


static func fuoco(distanza: float, forza := 1.0, secondi := 0.3) -> void:
	if attiva == null:
		return
	var f := attiva._fuoco
	if float(f["ora"]) <= 0.0:
		f["d"] = distanza
	f["a"] = distanza
	f["d_passo"] = absf(distanza - float(f["d"])) / maxf(secondi, 0.001)
	f["vuole"] = clampf(forza, 0.0, 1.0)
	f["passo"] = 1.0 / maxf(secondi, 0.001)


static func fuoco_via(secondi := 0.3) -> void:
	if attiva:
		attiva._fuoco["vuole"] = 0.0
		attiva._fuoco["passo"] = 1.0 / maxf(secondi, 0.001)


static func scia(quanto: float, secondi := 0.4) -> void:
	if attiva == null:
		return
	attiva._scia_vuole = clampf(quanto, 0.0, 1.0)
	attiva._scia_passo = 1.0 / maxf(secondi, 0.001)


static func ferma(secondi: float) -> void:
	if attiva:
		attiva._congelata = maxf(attiva._congelata, secondi)


static func azzera() -> void:
	if attiva == null:
		return
	var a := attiva
	a._rot = Vector3.ZERO
	a._rot_v = Vector3.ZERO
	a._pos = Vector3.ZERO
	a._pos_v = Vector3.ZERO
	a._campi.clear()
	a._scene.clear()
	a._corsa = 0.0
	a._onda = Vector3.ZERO
	a._congelata = 0.0
	a._fuoco["vuole"] = 0.0
	a._fuoco["ora"] = 0.0
	a._scia_ora = 0.0
	a._scia_vuole = 0.0


func _init() -> void:
	name = "RegiaCamera"
	process_priority = PRIORITA
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _enter_tree() -> void:
	attiva = self


func _exit_tree() -> void:
	if attiva == self:
		attiva = null


func _process(delta: float) -> void:
	var g := giocatore()
	if g == null:
		if _messa:
			azzera()
			_messa = false
		return
	var cam := g.camera
	if _congelata > 0.0:
		_congelata -= delta
	else:
		_avanza(delta, g)
	_metti(cam)
	_metti_fuoco(cam)
	_metti_scia(cam, delta)


func _avanza(delta: float, g: Player) -> void:
	# la molla dei colpi, a passi piccoli: uguale a 30 e a 144 fotogrammi al secondo
	var w := TAU * FREQUENZA
	var n := clampi(ceili(delta * 480.0), 1, 48)
	var h := delta / n
	for i in n:
		_rot_v += (-_rot * w * w - _rot_v * 2.0 * SMORZAMENTO * w) * h
		_rot += _rot_v * h
		_pos_v += (-_pos * w * w - _pos_v * 2.0 * SMORZAMENTO * w) * h
		_pos += _pos_v * h
	if _rot.length() < 0.002 and _rot_v.length() < 0.05:
		_rot = Vector3.ZERO
		_rot_v = Vector3.ZERO
	if _pos.length() < 0.00002 and _pos_v.length() < 0.0005:
		_pos = Vector3.ZERO
		_pos_v = Vector3.ZERO
	if _onda.y > 0.0:
		_onda.z += delta
		if _onda.z >= _onda.y:
			_onda = Vector3.ZERO
	for k in _campi.keys():
		var c: Array = _campi[k]
		c[0] = move_toward(c[0], c[1], float(c[2]) * delta)
		if c[0] == 0.0 and c[1] == 0.0:
			_campi.erase(k)
	var corre := g.sta_correndo() and g.is_on_floor() and Vector2(g.velocity.x, g.velocity.z).length() > 3.0
	_corsa = move_toward(_corsa, CAMPO_CORSA if corre and g.head_bob_enabled else 0.0, CAMPO_AL_SECONDO * delta)
	for k in _scene.keys():
		var s: Dictionary = _scene[k]
		s["peso"] = move_toward(s["peso"], s["vuole"], float(s["passo"]) * delta)
		if s["peso"] <= 0.0 and s["vuole"] <= 0.0:
			_scene.erase(k)


func _metti(cam: Camera3D) -> void:
	var gradi := _corsa
	for k in _campi:
		gradi += float(_campi[k][0])
	var rollio := 0.0
	if _onda.y > 0.0:
		rollio = _onda.x * sin(PI * smoothstep(0.0, 1.0, _onda.z / _onda.y))
	var serve := not _scene.is_empty() or _rot != Vector3.ZERO or _pos != Vector3.ZERO or gradi != 0.0 or rollio != 0.0 or corpo != Transform3D.IDENTITY
	if not serve and not _messa:
		return
	if not serve and not cam.transform.is_equal_approx(_scritta) and _campi.is_empty():
		_messa = false          # (una scena vecchia ha già preso la camera scrivendoci sopra: non le si toglie)
		return
	var base := float(Grafica.valore("fov"))
	var r := _rot + Vector3(0.0, 0.0, rollio)
	cam.transform = corpo * Transform3D(Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))), _pos)
	_scritta = cam.transform
	var fov := clampf(base + gradi, 20.0, 110.0)
	for k in _scene:
		var s: Dictionary = _scene[k]
		var p := smoothstep(0.0, 1.0, float(s["peso"]))
		# (i colpi valgono anche dentro le scene)
		var posa: Transform3D = (s["posa"] as Transform3D) * Transform3D(Basis.from_euler(_rot * (PI / 180.0)), _pos)
		cam.global_transform = posa if p >= 1.0 else cam.global_transform.interpolate_with(posa, p)
		if float(s["campo"]) > 0.0:
			fov = lerpf(fov, float(s["campo"]), p)
	cam.fov = fov
	_messa = serve


func _metti_fuoco(cam: Camera3D) -> void:
	var f := _fuoco
	var delta := get_process_delta_time()
	f["ora"] = move_toward(f["ora"], f["vuole"], float(f["passo"]) * delta)
	if f.has("a"):
		f["d"] = move_toward(f["d"], f["a"], float(f["d_passo"]) * delta)
	var forza := float(f["ora"]) if int(Grafica.valore("profondita_campo")) > 0 else 0.0
	if forza <= 0.0 and not _fuoco_messo:
		return
	var a := cam.attributes as CameraAttributesPractical
	if a == null:
		if forza <= 0.0:
			return
		a = CameraAttributesPractical.new()
		cam.attributes = a
	if forza <= 0.0:
		_fuoco_messo = false
		a.dof_blur_near_enabled = false
		Grafica._applica_camera()
		return
	_fuoco_messo = true
	var d := float(f["d"])
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = d * 1.12
	a.dof_blur_far_transition = d * 0.9
	a.dof_blur_near_enabled = d > 0.35
	a.dof_blur_near_distance = d * 0.86
	a.dof_blur_near_transition = d * 0.5
	a.dof_blur_amount = 0.12 * forza


## La scia segue l'opzione «Scia nei tubi» e il preset; al basso non c'è.
func _metti_scia(cam: Camera3D, delta: float) -> void:
	_scia_ora = move_toward(_scia_ora, _scia_vuole, _scia_passo * delta)
	var livello := int(Grafica.valore("ssr"))        # 0 al basso, poi 1, 2, 3 coi preset
	var forza := _scia_ora if bool(Grafica.valore("scia_tubi")) and livello > 0 else 0.0
	if forza <= 0.0:
		if _scia and _scia.enabled:
			_scia.spegni()
		return
	if _scia == null:
		_scia = SciaCamera.new()
	if cam.compositor == null:
		cam.compositor = Compositor.new()
	if not cam.compositor.compositor_effects.has(_scia):
		cam.compositor.compositor_effects = cam.compositor.compositor_effects + [_scia]
	_scia.quanto = forza
	_scia.letture = [4, 4, 8, 12][livello]
	_scia.enabled = true
