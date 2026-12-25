class_name LuceOcchio
extends SpotLight3D
## «Dove arriva la sua luce, ti vede» (jilly-mente, intervento 1). Il faro nell'occhio di lei: sta nell'occhio, gira con
## l'iride, disegna sul mondo la sua iride. Se la sua luce ti tocca, ti vede; se accanto a te il pavimento è nero, no.
## La regola e l'immagine leggono la stessa cosa: cono e portata sono quelli della luce, i raggi seguono la sua ombra.
##   var f := LuceOcchio.new(); medusa.add_child(f); f.accendi()
##   f.mira = punto                 # dove guarda, se non ti vede (lo spazza chi conduce la scena)
##   f.visto                        # ti vede (due raggi liberi su tre, dentro il cono, per TEMPO_VISTO)
## L'interruttore di tutto: LuceOcchio.faro = false (l'occhio torna a seguire sempre il giocatore, senza luce).

signal trovato
signal perso

## Interruttore generale: falso, com'era (24 ottobre).
static var faro := true

const DISEGNO := "res://assets/lei/iride_faro.png"
const ROSA := Color(1.0, 0.62, 0.80)
## Mezzo cono (gradi): largo mentre cerca, stretto su di te come un seguipersona.
const LARGO := 24.0
const STRETTO := 7.0
const STRINGE := 0.35
const TEMPO_VISTO := 0.35
## Quanto il bordo del cono è già buio: dentro la regola vale solo la parte che si vede accesa.
const BORDO := 0.9

@export var energia := 60.0
@export var portata := 26.0
## La lanterna scoperta ti tradisce: basta un raggio su tre.
var lanterna_scoperta := false
## Dove guarda quando non ti vede (nel mondo).
var mira := Vector3.ZERO
## Quanti gradi al secondo gira la luce verso [member mira].
var rapidita := 40.0
var visto := false
## Da quanto ti tocca la sua luce (s).
var t_visto := 0.0
## Quanto la palpebra copre la luce (0 aperto, 1 chiuso): la muove il volto.
var palpebra := 0.0
## Quanta luce passa (0-1): fra le dita, mentre si copre l'occhio con le mani.
var velo := 1.0
var acceso := false
## Falso: ti illumina ma non ti riconosce (la prima passata, le scene guidate).
var riconosce := true

var _medusa: MedusaAffacciata
var _k := 0.0                 # 0 largo, 1 stretto su di te
var _quanto := 0.0            # accensione
var _dir := Vector3.BACK
var _raggi := PackedVector3Array()


func _init() -> void:
	name = "LuceOcchio"
	top_level = true
	light_color = ROSA
	light_energy = 0.0
	spot_range = portata
	spot_angle = LARGO
	spot_angle_attenuation = 0.55
	spot_attenuation = 0.5
	light_size = 0.0
	light_volumetric_fog_energy = 0.4
	light_bake_mode = Light3D.BAKE_DISABLED
	shadow_enabled = true
	shadow_bias = 0.04
	shadow_normal_bias = 1.2
	visible = false
	set_meta(&"risveglio_ignora", true)


func _ready() -> void:
	_medusa = get_parent() as MedusaAffacciata
	spot_range = portata
	if ResourceLoader.exists(DISEGNO):
		light_projector = load(DISEGNO)
	Lei.occhi.append(self)


func _exit_tree() -> void:
	Lei.occhi.erase(self)


## Si accende in [param secondi], guardando verso [param verso].
func accendi(verso := Vector3.INF, secondi := 0.6) -> void:
	if not faro:
		return
	acceso = true
	visible = true
	if verso.is_finite():
		mira = verso
		_dir = (verso - _origine()).normalized()
	t_visto = 0.0
	visto = false
	_k = 0.0
	create_tween().tween_property(self, ^"_quanto", 1.0, maxf(secondi, 0.01)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func spegni(secondi := 0.4) -> void:
	acceso = false
	_lascia()
	var tw := create_tween()
	tw.tween_property(self, ^"_quanto", 0.0, maxf(secondi, 0.01))
	tw.tween_callback(func() -> void: visible = acceso)


func _origine() -> Vector3:
	var o := _medusa.get_eye_position() if _medusa else Vector3.ZERO
	return o if o != Vector3.ZERO else (_medusa.global_position + Vector3.UP * 1.6 if _medusa else global_position)


func _physics_process(delta: float) -> void:
	if not visible or not is_inside_tree():
		return
	var g := GameState.player
	var o := _origine()
	var verso := mira
	if visto and g and is_instance_valid(g):
		verso = g.camera.global_position + Vector3.DOWN * 0.35
	var d := verso - o
	if d.length() > 0.05:
		var meta := d.normalized()
		var ang := _dir.angle_to(meta)
		if ang > 0.0005:
			# (parte e arriva piano: non è un servomotore)
			var passo := deg_to_rad((220.0 if visto else rapidita) * delta) * clampf(rad_to_deg(ang) / 6.0, 0.12, 1.0)
			_dir = _dir.slerp(meta, clampf(passo / ang, 0.0, 1.0)).normalized()
	_k = move_toward(_k, 1.0 if visto else 0.0, delta / STRINGE)
	var e := _k * _k * (3.0 - 2.0 * _k)
	spot_angle = lerpf(LARGO, STRETTO, e)
	light_energy = energia * _quanto * velo * (1.0 - palpebra) * lerpf(1.0, 1.5, e) * Grafica.forza_senza_sagoma(self, 0.6)
	# (la luce nasce appena davanti all'iride: il viso di lei non la copre)
	global_transform = Transform3D(Basis.looking_at(_dir, Vector3.UP if absf(_dir.y) < 0.98 else Vector3.RIGHT), o + _dir * 0.16)
	if not acceso or g == null or not is_instance_valid(g):
		_lascia()
		return
	var ora := riconosce and palpebra < 0.6 and tocca(g)
	t_visto = minf(t_visto + delta, 1.0) if ora else maxf(t_visto - delta * 2.0, 0.0)
	if not visto and t_visto >= TEMPO_VISTO:
		visto = true
		trovato.emit()
	elif visto and t_visto <= 0.0:
		_lascia()


func _lascia() -> void:
	t_visto = 0.0
	if visto:
		visto = false
		perso.emit()


## La sua luce tocca il giocatore adesso: due raggi liberi su tre (viso, petto, stivali), uno se la lanterna è scoperta.
func tocca(g: Player) -> bool:
	var piedi := g.global_position
	var testa := g.camera.global_position
	var alto := maxf(testa.y - piedi.y, 0.3)
	var liberi := 0
	for q in [testa, piedi + Vector3.UP * alto * 0.6, piedi + Vector3.UP * 0.15]:
		if illumina(q, [g.get_rid()]):
			liberi += 1
	return liberi >= (1 if lanterna_scoperta else 2)


## Il punto [param q] è dentro la sua luce: nel cono acceso, entro la portata, senza niente in mezzo.
func illumina(q: Vector3, esclusi: Array[RID] = []) -> bool:
	var d := q - global_position
	if d.length() > spot_range * 0.95 or (-global_basis.z).angle_to(d) > deg_to_rad(spot_angle * BORDO):
		return false
	var r := PhysicsRayQueryParameters3D.create(global_position, q, Layers.WORLD | Layers.PROPS, esclusi)
	return get_world_3d().direct_space_state.intersect_ray(r).is_empty()


static func _avanti(n: Node3D) -> Vector3:
	return -n.global_basis.z
