class_name Aiuti
extends Node
## Gli aiuti dei bambini (build di stupore, interfaccia 4): un disegno alla volta, che si traccia da solo solo se non ci
## arrivi. Chi il gesto l'ha già fatto non lo vede mai; nessuno torna più di due volte in una partita. Sta sotto l'Hud.
##
## Per le altre squadre:
##   Aiuti.chiedi(&"sdraiati", [&"crouch"])   adesso serve questo gesto: il disegno e il suo tasto, finché non lo si fa
##   Aiuti.fatto(&"sdraiati")                 fatto: il disegno se ne va, e il gesto è imparato
##   Aiuti.imparato(&"corri")
## I nomi sono quelli dei disegni in assets/ui/icone.

## gesto -> azioni (il tasto disegnato sotto). Vuoto: il mouse o la levetta destra.
const GESTI := {
	&"guarda": [], &"cammina": [&"move_forward", &"move_left", &"move_back", &"move_right"], &"corri": [&"sprint"],
	&"abbassati": [&"crouch"], &"salta": [&"jump"], &"aspira": [&"suck"], &"spruzza": [&"spray"], &"lampada": [&"copri"],
	&"gira_foto": [&"interact"], &"sdraiati": [&"crouch"], &"siediti": [&"interact"],
}
## Dopo quanti secondi di difficoltà arriva.
const ATTESE := {&"guarda": 5.0, &"cammina": 4.0, &"corri": 6.0, &"abbassati": 2.0, &"salta": 2.0, &"aspira": 3.0, &"spruzza": 4.0}
const VOLTE := 2
const RESTA := 9.0
const RIPOSO := 12.0
const LATO := 120.0
const Y := 576.0

static var attuale: Aiuti

var player: Player
## L'aiuto che si vede adesso, o &"".
var mostrato: StringName = &""

var _radice: Control
var _box: VBoxContainer
var _disegno: DisegnoPastello
var _da := {}              # gesto -> secondi di difficoltà
var _resta := 0.0
var _riposo := 0.0
var _chiesto: StringName = &""
var _yaw := 0.0
var _pitch := 0.0
var _dove := Vector3.INF
var _strada := 0.0
var _girato := 0.0
var _colpiti := 0
var _t := 0.0


static func chiedi(gesto: StringName, _azioni: Array = []) -> void:
	if is_instance_valid(attuale):
		attuale._chiesto = gesto


static func fatto(gesto: StringName) -> void:
	Interfaccia.gesto_imparato(gesto)
	if is_instance_valid(attuale):
		if attuale._chiesto == gesto:
			attuale._chiesto = &""
		if attuale.mostrato == gesto:
			attuale._via()


## Vero se adesso c'è un aiuto a schermo (gli altri avvisi aspettano).
static func a_schermo() -> bool:
	return is_instance_valid(attuale) and attuale.mostrato != &""


static func imparato(gesto: StringName) -> bool:
	return Interfaccia.gesto_fatto(gesto)


func _init(radice: Control = null) -> void:
	name = "Aiuti"
	_radice = radice


func _ready() -> void:
	attuale = self
	player.jumped.connect(func(): fatto(&"salta"))
	player.crouch_changed.connect(func(g): if g: fatto(&"abbassati"))
	if player.water_pack:
		player.water_pack.suck_started.connect(func(): fatto(&"aspira"))
		player.water_pack.jet_hit.connect(func(c, _p, _n): if c is WaterHitbox: fatto(&"spruzza"))
		player.water_pack.tank_empty.connect(func(): _da[&"aspira"] = maxf(_da.get(&"aspira", 0.0), 1.5))


func _exit_tree() -> void:
	if attuale == self:
		attuale = null


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if not player.input_enabled or int(Preferenze.valore(&"aiuti")) == 0:
		if mostrato != &"":
			_via(0.1)
		_dove = Vector3.INF
		_da.clear()
		return
	_guarda_il_giocatore(delta)
	_t -= delta
	if _t <= 0.0:
		_t = 0.2
		_difficolta(0.2)
	if mostrato != &"":
		_resta -= delta
		if _resta <= 0.0 or imparato(mostrato) and mostrato != _chiesto:
			_via()
		return
	_riposo = maxf(0.0, _riposo - delta)
	if _chiesto != &"":
		_mostra(_chiesto)
		return
	if _riposo > 0.0 or not _calmo():
		return
	for g in ATTESE:
		if float(_da.get(g, 0.0)) >= ATTESE[g] and not imparato(g) and Interfaccia.volte(StringName("aiuto_" + g)) < VOLTE:
			_mostra(g)
			return


## Mentre lei è fuori o comanda una scena, nessun disegno.
func _calmo() -> bool:
	return Regista.stato != Regista.Stato.COPIONE and not Regista.lei_comanda()


func _guarda_il_giocatore(delta: float) -> void:
	_girato += absf(angle_difference(_yaw, player.yaw)) + absf(_pitch - player.pitch)
	_yaw = player.yaw
	_pitch = player.pitch
	if _girato > 0.6:
		_imparo(&"guarda")
	var qui := player.global_position
	if _dove == Vector3.INF or _dove.distance_to(qui) > 1.0:
		_dove = qui
	_strada += _dove.distance_to(qui)
	_dove = qui
	if _strada > 1.2:
		_imparo(&"cammina")
	if player.is_running():
		_imparo(&"corri")
	_conta(&"guarda", not imparato(&"guarda"), delta)
	_conta(&"cammina", not imparato(&"cammina") and imparato(&"guarda"), delta)
	var avanti := Input.get_action_strength(&"move_forward") > 0.7
	_conta(&"corri", not imparato(&"corri") and avanti and Vector2(player.velocity.x, player.velocity.z).length() > 1.0, delta)


func _imparo(g: StringName) -> void:
	if not imparato(g):
		fatto(g)


func _conta(g: StringName, difficile: bool, delta: float) -> void:
	_da[g] = float(_da.get(g, 0.0)) + delta if difficile else maxf(0.0, float(_da.get(g, 0.0)) - delta * 2.0)


## Le difficoltà che costano un raggio: cinque volte al secondo.
func _difficolta(delta: float) -> void:
	var avanti := Input.get_action_strength(&"move_forward") > 0.5
	var fermo := Vector2(player.velocity.x, player.velocity.z).length() < 0.4
	var basso := false
	var alto := false
	if avanti and fermo and not (imparato(&"abbassati") and imparato(&"salta")):
		var su := _libero(1.45)
		var giu := _libero(0.55)
		basso = giu and not su
		alto = not _libero(0.35) and _libero(1.15) and su
	_conta(&"abbassati", basso, delta)
	_conta(&"salta", alto, delta)
	var pack := player.water_pack
	var ho := pack != null and pack.equipped and pack.tank_enabled
	_conta(&"aspira", ho and not imparato(&"aspira") and pack.tank_amount < pack.tank_capacity * 0.05 and _acqua_vicina(), delta)
	_conta(&"spruzza", ho and not imparato(&"spruzza") and pack.tank_amount > pack.tank_capacity * 0.3 and not pack.is_spraying and _bersaglio_davanti(), delta)


## Davanti ai piedi, a [param quota] m da terra, si passa?
func _libero(quota: float) -> bool:
	var da := player.global_position + Vector3.UP * quota
	var dir := -player.get_aim_basis().z
	dir.y = 0.0
	var q := PhysicsRayQueryParameters3D.create(da, da + dir.normalized() * 1.1, Layers.WORLD, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _acqua_vicina() -> bool:
	if player.water_pack.find_suction_source() != null:
		return true
	for s in get_tree().get_nodes_in_group(&"water_sources"):
		if s is Node3D and (s as Node3D).global_position.distance_to(player.global_position) < 3.5 and s.can_give_water():
			return true
	return false


func _bersaglio_davanti() -> bool:
	var aim := player.get_aim_transform()
	var q := PhysicsRayQueryParameters3D.create(aim.origin, aim.origin - aim.basis.z * 9.0, Layers.WORLD | Layers.WATER_TARGETS, [player.get_rid()])
	q.collide_with_areas = true
	var h := player.get_world_3d().direct_space_state.intersect_ray(q)
	return not h.is_empty() and h.collider is WaterHitbox


# --- Il disegno --------------------------------------------------------------------------------

func _mostra(g: StringName) -> void:
	if not DisegnoPastello.pronto(String(g)):
		return      # (lo si sta leggendo nel thread: si riprova al passo dopo)
	_via(0.0)
	mostrato = g
	_resta = RESTA * (1.6 if Preferenze.valore(&"avvisi_lunghi") else 1.0)
	_da[g] = 0.0
	Interfaccia.conta(StringName("aiuto_" + g))
	_box = VBoxContainer.new()
	_box.name = "Aiuto"
	_box.alignment = BoxContainer.ALIGNMENT_END
	_box.add_theme_constant_override("separation", 0)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.offset_left = -150
	_box.offset_right = 150
	_box.offset_top = Y - 360.0 - LATO * 0.5 - 25.0
	_box.offset_bottom = Y - 360.0 + LATO * 0.5 + 25.0
	_radice.add_child(_box)
	_disegno = DisegnoPastello.nuovo(String(g), LATO, 0.5)
	_disegno.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(_disegno)
	_disegno.traccia()
	var t := TastoDisegnato.nuovo(GESTI.get(g, []))
	_box.add_child(t)
	t.modulate.a = 0.0
	t.create_tween().tween_property(t, ^"modulate:a", 1.0, 0.15).set_delay(0.3)


func _via(durata := 0.25) -> void:
	if mostrato == &"":
		return
	mostrato = &""
	_riposo = RIPOSO
	var b := _box
	_box = null
	if not is_instance_valid(b):
		return
	if durata <= 0.0 or not b.is_inside_tree():
		b.queue_free()
		return
	_disegno.cancella(durata)
	var tw := b.create_tween()
	tw.tween_property(b.get_child(1), ^"modulate:a", 0.0, durata)
	tw.tween_callback(b.queue_free)
