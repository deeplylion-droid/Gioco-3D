extends Node
## Quanta luce diretta arriva dove serve vedere, nelle tre età della sala (SalaDiPrima): la strada per tornare dalla piscina alla porta, le
## Polaroid, i bordi delle vasche. Senza disegnare: la formula delle lampade del motore, coi muri che la fermano (raggi) e le bianche al 40%.
## Numeri relativi: servono a confrontare un'età con l'altra.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/sala/luce_a_terra.gd

const LEVEL := "res://scenes/sala_principale.tscn"
const PUNTI := {
	"porta": Vector3(0, 0, 19.0), "davanti alla vasca": Vector3(0, 0, 14.6), "angolo est": Vector3(5.8, 0, 13.4), "fianco est": Vector3(6.6, 0, 9.0),
	"bordo piscina sud-est": Vector3(8.0, 0, 4.4), "bordo piscina est": Vector3(8.2, 0, -2.0), "spiaggia est": Vector3(8.2, 0, -8.6), "spiaggia": Vector3(0, 0, -13.4),
	"fianco ovest": Vector3(-8.6, 0, 9.0), "angolo ovest": Vector3(-6.0, 0, 14.0), "bimbi": Vector3(-12.5, 0, -4.5), "bimbi nord": Vector3(-8.4, 0, -14.0),
	"scaletta est": Vector3(7.4, 0, -4.0), "scaletta ovest": Vector3(-7.4, 0, 1.0),
	"P04 (bimbi)": Vector3(-16.03, 1.25, -15.35), "P05 (fondo piscina)": Vector3(1.2, -2.15, 2.9), "P08 (fianco ovest)": Vector3(-8.9, 0.03, 6.6), "P09 (bimbi)": Vector3(-9.9, 0.02, -9.4),
}

## L'apertura della cupola: il centro, alla quota del bordo, e il raggio.
const CUPOLA := Vector3(0.0, 12.5, -5.0)
const CUPOLA_RAGGIO := 13.0

var livello: Node3D


var _bianche: Node


func _ready() -> void:
	_run.call_deferred()


func _passano(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _luce(p: Vector3) -> float:
	var spazio := get_tree().root.world_3d.direct_space_state
	var tot := 0.0
	for l: Light3D in livello.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree() or l.light_energy <= 0.001:
			continue
		var c := l.light_color
		var e := l.light_energy * (0.2126 * c.srgb_to_linear().r + 0.7152 * c.srgb_to_linear().g + 0.0722 * c.srgb_to_linear().b)
		e *= _bianche.call(&"_fattore_di", l) if _bianche else 1.0
		var da := l.global_position
		var verso: Vector3
		if l is DirectionalLight3D:
			# (entra solo dalla cupola: il tetto non ha un corpo che fermi il raggio)
			verso = l.global_basis.z
			da = p + verso * 60.0
			var su := p + verso * ((CUPOLA.y - p.y) / maxf(verso.y, 0.05))
			if verso.y < 0.05 or Vector2(su.x - CUPOLA.x, su.z - CUPOLA.z).length() > CUPOLA_RAGGIO:
				continue
		else:
			verso = p.direction_to(da)
			var d := p.distance_to(da)
			var r := l.get_param(Light3D.PARAM_RANGE)
			if d > r:
				continue
			e *= pow(maxf(1.0 - pow(d / r, 4.0), 0.0), 2.0) * pow(maxf(d, 0.0001), -l.get_param(Light3D.PARAM_ATTENUATION))
			if l is SpotLight3D:
				var a := cos(deg_to_rad((l as SpotLight3D).spot_angle))
				var s := maxf((-verso).dot(-l.global_basis.z), a)
				e *= 1.0 - pow(maxf(0.0001, (1.0 - s) / (1.0 - a)), (l as SpotLight3D).spot_angle_attenuation)
		e *= maxf(verso.y, 0.0)
		if e < 0.0005:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.05, da - verso * 0.35, Layers.WORLD)
		if l.shadow_enabled and not spazio.intersect_ray(q).is_empty():
			continue
		tot += e
	return tot


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	GameState.reset_progress()
	Engine.set_meta(&"precarica_torre_spento", true)
	livello = (load(LEVEL) as PackedScene).instantiate()
	for via: NodePath in [^"Interni", ^"Risalita"]:
		var n := livello.get_node_or_null(via)
		if n:
			n.get_parent().remove_child(n)
			n.free()
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	await _passano(200)
	for b in get_tree().root.find_children("*", "VarianteLuci", true, false):
		_bianche = b
	var p := GameState.player
	p.set_physics_process(false)
	var lamp := livello.get_node_or_null(^"Vasca/Sfarfallio")
	if lamp:
		lamp.call(&"turn_on")
	await _passano(200)
	var tab := {}
	for nome: String in PUNTI:
		tab[nome] = [_luce(PUNTI[nome])]
	if "muore_ogni" in LuciSalaRegia:
		LuciSalaRegia.muore_ogni = Vector2(0.02, 0.03)
		LuciSalaRegia.muore_in = 0.1
	for giro in 4:
		p.teleport(Vector3(8.2, 0, -2.0), giro * PI / 2.0, 0.0)
		await _passano(500)
	for nome: String in PUNTI:
		tab[nome].append(_luce(PUNTI[nome]))
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passano(200)
	for nome: String in PUNTI:
		tab[nome].append(_luce(PUNTI[nome]))
	print("%-26s %8s %8s %8s   dopo/prima" % ["dove", "entra", "piscina", "buio"])
	for nome: String in tab:
		var t: Array = tab[nome]
		print("%-26s %8.3f %8.3f %8.3f   %.2f" % [nome, t[0], t[1], t[2], t[1] / maxf(t[0], 0.0001)])
	print("RISULTATO: %d punti, 0 falliti" % tab.size())
	get_tree().quit()
