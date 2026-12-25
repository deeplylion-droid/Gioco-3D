class_name ContaTorre
extends Node
## La conta (torre_inseguimento.md, intervento 8; rifatta per la 0.8.0: "deve far sudare"). Lasci l'ultima pedana alta e
## senti un colpo sullo scafo, lassù: si spegne un piano di luci. Un altro, più giù. Dieci colpi, e il buio scende verso di
## te: sta contando, come a nascondino. Tu corri, e davanti la strada resta accesa: la bocca del serpente è l'ultima a
## spegnersi, anzi si accende di più a ogni colpo. Se al decimo sei ancora fuori, arriva col suo avviso intero.
## Sempre giusta e sempre stretta: il prossimo colpo guarda quanta strada ti manca ([method stima]). Chi corre sente i colpi
## alle spalle, chi cammina arriva col fiato corto, chi sta fermo viene preso. Se cadi in una vasca lei aspetta che risali.
## Figlia di SalaTorre ([member SalaTorre.conta]); imboccato il tubo, la conta finisce e il gioco è acchiapparella.

signal colpo(n: int)
signal finita

const COLPI := 10
const ALTO := 14.0
const BASSO := -18.0
## Il colpo più fitto e il più rado (s): qualunque cosa faccia il giocatore, la conta sta qui dentro.
const PASSO := Vector2(0.38, 2.2)
## 1: il decimo colpo cade quando si arriva alla bocca. Chi è in anticipo sente la conta accelerare, a chi è in ritardo i
## numeri si allungano (richiesta del direttore, 25 dicembre).
const LARGA := 1.0
## La quota da cui comincia (l'ultima pedana alta è a -12: si parte imboccando lo scivolo) e quella sotto cui si è al fondo.
const PARTE := -12.5
const FONDO := -17.0
## Quanto manca alla bocca correndo, per quota (s): misurato col giocatore di test_conta.
const MANCA := [[-12.5, 5.4], [-15.0, 4.4], [-17.6, 1.9], [-20.0, 1.6]]
## Quanto aspetta il primo colpo quando si comincia scivolando.
const SUBITO := 0.5
## Quanto aspetta dopo che lei si è staccata dall'oblò, e quanto al fondo se il giocatore non l'ha mai guardata.
const SILENZIO := 1.6
const SENZA_OCCHIO := 14.0
## Le lampade entro tanti metri dalla bocca del serpente restano accese fino al decimo colpo, e crescono.
const VICINO := 4.6
## Dopo il decimo: l'avviso intero (il rosa che sale nella vasca del fondo).
const AVVISO := 3.5

var torre: Node3D
var n := 0
var in_corso := false
var _t := 0.0
var _al_fondo := 0.0
var _luci: Array[Dictionary] = []
var _rosa: OmniLight3D
var _chiusa := false
var _da := Vector3.INF
## Caduto in una vasca di raccolta: sta tornando allo scivolo.
var _risale := false
var _guida: OmniLight3D
var _bocca := Vector3.ZERO
var _voce: Node


## Lei si è staccata dall'oblò: tocca a te scappare.
func comincia(aspetta := SILENZIO) -> void:
	if in_corso or _chiusa:
		return
	in_corso = true
	_t = aspetta
	n = 0
	_bocca = torre.global_transform * SalaTorre.b([37.6, 17.4, -18.15])
	_raccogli()
	_accendi_guida()
	var sc: ScarichiTorre = torre.get("scarichi_torre")
	if sc:
		sc.fermo = true      # sta contando: non può essere anche negli scarichi


## Il giocatore è nel tubo.
func chiudi() -> void:
	_chiusa = true
	in_corso = false
	if _rosa:
		_rosa.light_energy = 0.0
	if _guida:
		_guida.light_energy = 0.0


## Le luci della torre col loro piano (1 in cima, 9 in fondo; 10: la bocca del tubo). Il rosa del pozzo non si tocca.
func _raccogli() -> void:
	_luci.clear()
	var radice := torre.get_node_or_null(^"Luci")
	if radice == null:
		return      # (la torre senza luci dei test)
	for l: Light3D in radice.find_children("*", "Light3D", true, false):
		_luci.append({"luce": l, "piano": _piano(l)})
	# i vetri accesi delle lampade si spengono con le loro luci
	for m: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override if m.material_override else (m.mesh.surface_get_material(0) if m.mesh and m.mesh.get_surface_count() > 0 else null)
		if mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
			_luci.append({"mesh": m, "piano": _piano(m)})


## Il piano di una lampada: quelle attorno alla bocca del serpente restano fino al decimo colpo.
func _piano(l: Node3D) -> int:
	return COLPI if l.global_position.distance_to(_bocca) < VICINO else piano_di(l.global_position.y - torre.global_position.y)


static func piano_di(y: float) -> int:
	return clampi(1 + int((ALTO - y) / ((ALTO - BASSO) / 9.0)), 1, 9)


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if _chiusa or p == null or not is_instance_valid(p) or GameState.is_dying:
		return
	if p.binario:
		chiudi()       # è nel serpente (non ci si fida solo dell'area sulla bocca)
		return
	var q := torre.global_transform.affine_inverse() * p.global_position
	if not in_corso:
		_aspetta(q, delta)
		return
	# in una vasca di raccolta il tempo si ferma: si riparte quando si è risaliti (mai punire due volte la stessa caduta)
	if n < COLPI and p.is_in_water() and q.y > FONDO - 1.0:
		_risale = true
	# (e fuori dall'acqua c'è ancora la scaletta e la strada fino all'imbocco: lei aspetta finché non si scivola di nuovo.
	# Prima ripartiva subito, e chi cadeva una volta arrivava alla bocca al decimo colpo: test_strada_080)
	if _risale:
		_risale = not p.is_sliding and q.y > FONDO
		return
	_t -= delta
	if n >= COLPI:
		if _rosa:
			_rosa.light_energy = 7.0 * smoothstep(AVVISO, 0.4, _t)
		if _t <= 0.0:
			in_corso = false
			_chiusa = true
			finita.emit()
		return
	if _t <= 0.0:
		n += 1
		_t = clampf(stima(q) * LARGA / (COLPI - n), PASSO.x, PASSO.y) if n < COLPI else AVVISO
		_batti()


## Comincia imboccando lo scivolo dopo l'ultima pedana alta (o, ripartendo da un checkpoint più in basso, appena ci si
## muove). Al fondo senza conta (le partenze di prova): quando lei si stacca dall'oblò, o dopo [constant SENZA_OCCHIO].
func _aspetta(q: Vector3, delta: float) -> void:
	if q.x < 20.0 or q.x > 40.2 or q.z > -3.8 or q.z < -26.2 or q.y > PARTE:
		_da = Vector3.INF
		_al_fondo = 0.0
		return
	if q.y > FONDO:
		if _da == Vector3.INF:
			_da = q
		if _da.distance_to(q) > 1.0:
			comincia(SUBITO)
		return
	_al_fondo += delta
	if _al_fondo > SENZA_OCCHIO:
		comincia()


## Quanti secondi mancano alla bocca, correndo, da [param q] (nella torre).
static func stima(q: Vector3) -> float:
	for i in range(1, MANCA.size()):
		if q.y >= MANCA[i][0]:
			return lerpf(MANCA[i][1], MANCA[i - 1][1], clampf(inverse_lerp(MANCA[i][0], MANCA[i - 1][0], q.y), 0.0, 1.0))
	return MANCA[-1][1]


## La bocca del serpente si accende di più a ogni colpo: più è buio sopra, più si vede dove andare.
func _accendi_guida() -> void:
	if _guida:
		return
	_guida = OmniLight3D.new()
	_guida.name = "GuidaBocca"
	_guida.light_color = Color(1.0, 0.72, 0.36)
	_guida.light_energy = 0.0
	_guida.omni_range = 11.0
	_guida.light_volumetric_fog_energy = 2.5
	_guida.set_meta(&"risveglio_ignora", true)
	add_child(_guida)
	_guida.global_position = _bocca + Vector3(0.75, 0.25, 0.0)     # dentro il tubo: la bocca è un cerchio acceso


func _batti() -> void:
	# il colpo scende con il buio, da sopra la testa fin dietro il muro
	var p := RegiaCamera.giocatore()
	var z := p.global_position.z if p else _bocca.z
	var y := lerpf(ALTO, BASSO, float(n - 1) / (COLPI - 1))
	Audio.suona(&"conta_scafo", Vector3(torre.global_position.x + 40.0, torre.global_position.y + y, z), 0.0, lerpf(1.1, 0.8, float(n - 1) / (COLPI - 1)))
	_canta()
	for d in _luci:
		if int(d["piano"]) == n:
			_spegni(d)
	if n == COLPI:
		_accendi_vasca()
	if _guida:
		var tw := _guida.create_tween()
		tw.tween_property(_guida, "light_energy", 0.45 * n, 0.12)
		for d in _luci:
			if n < COLPI and int(d["piano"]) == COLPI and d.has("luce") and (d["luce"] as Light3D).light_energy > 0.0:
				(d["luce"] as Light3D).light_energy *= 1.07
	RegiaCamera.colpo(Vector3.DOWN, 0.25 + 0.05 * n, 0.8)
	colpo.emit(n)


## La sua voce, dal pozzo: una nota a bocca chiusa per colpo, la decima è quella che vuol dire «arrivo» (Audio.ContaLei).
func _canta() -> void:
	if _voce == null:
		var dove := Node3D.new()
		add_child(dove)
		dove.global_position = torre.global_transform * SalaTorre.b([31.0, 15.0, -18.5])
		_voce = Audio.ContaLei.new()
		dove.add_child(_voce)
		_voce._dove = dove
		_voce._quante = COLPI
	_voce._canta(n)


## Spenta in un attimo, come staccata dalla corrente (non visible: gli altri la possono riaccendere con le ripartenze).
func _spegni(d: Dictionary) -> void:
	if d.has("luce") and is_instance_valid(d["luce"]):
		var l: Light3D = d["luce"]
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", l.light_energy * 1.6, 0.04)
		tw.tween_property(l, "light_energy", 0.0, 0.10)
		tw.tween_callback(func(): l.visible = false)
	elif d.has("mesh") and is_instance_valid(d["mesh"]):
		(d["mesh"] as MeshInstance3D).visible = false


func _accendi_vasca() -> void:
	var v: Dictionary = torre.get("dati")["vasca_fondo"]
	var r: Array = v["rett"]
	_rosa = OmniLight3D.new()
	_rosa.light_color = Serpentone.ROSA
	_rosa.light_energy = 0.0
	_rosa.omni_range = 9.0
	_rosa.light_volumetric_fog_energy = 3.0
	_rosa.set_meta(&"risveglio_ignora", true)
	add_child(_rosa)
	_rosa.global_position = torre.global_transform * Vector3((r[0] + r[2]) / 2.0, float(v["acqua"]) + 0.25, -(r[1] + r[3]) / 2.0)
