extends Node
## Chi fa la luce nella sala dopo il blackout, camera per camera (le nove di giro_sala): di ogni lampada accesa quanto mette, in media
## sull'immagine, sulle superfici e nella nebbia. Conti fatti qui, senza disegnare: luce diretta con la sua ombra, senza rimbalzo. Servono per
## sapere quale abbassare; quanto è buia la stanza lo dice lo scatto.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/sala/chi_fa_luce.gd [3,5]

const GIRO := preload("res://tests/squadre/sala/giro_sala.gd")
const RAGGI := Vector2i(24, 14)
const PASSI := 24
const ALBEDO := 0.35
const DENSITA := 0.015
## Per una lampada con l'ombra si guarda se la vede; quelle senza ombra passano i muri.
const MURI := 1

var livello: Node3D


func _ready() -> void:
	_run.call_deferred()


func _passano(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Engine.set_meta(&"precarica_torre_spento", true)
	GameState.reset_progress()
	livello = (load("res://scenes/sala_principale.tscn") as PackedScene).instantiate()
	for via: NodePath in [^"Interni", ^"Risalita"]:
		var n := livello.get_node_or_null(via)
		if n:
			n.get_parent().remove_child(n)
			n.free()
	get_tree().root.add_child(livello)
	get_tree().current_scene = livello
	await _passano(30)
	var p := GameState.player
	p.set_physics_process(false)
	p.stand_eye_height = 1.7
	p.teleport(Vector3(1.0, -9.0, 32.0), 0.0, 0.0)
	await _passano(20)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	await _passano(240)
	var campana := livello.get_node_or_null(^"Gioco/Campana")
	if campana:
		campana.call(&"comanda", &"fuori")
	var args := OS.get_cmdline_user_args().slice(1)
	var quali: Array = Array(args[0].split(",")).map(func(s: String) -> int: return int(s)) if not args.is_empty() else range(1, GIRO.BUIO.size() + 1)
	for i: int in quali:
		var v: Array = GIRO.BUIO[i - 1]
		var d: Vector3 = v[1] - (v[0] + Vector3.UP * p.stand_eye_height)
		p.teleport(v[0], atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		await _passano(60)
		_guarda(i)
	print("RISULTATO: fatto, 0 falliti")
	get_tree().quit()


func _guarda(quale: int) -> void:
	var cam := get_viewport().get_camera_3d()
	LuciBianche.call(&"ripristina")      # (le energie di base: il 40% delle bianche si mette qui sotto)
	var sp := cam.get_world_3d().direct_space_state
	# i raggi dell'immagine: dove arrivano, con che normale, e i punti dell'aria lungo la strada
	var raggi: Array = []
	var dim := get_viewport().get_visible_rect().size
	for y in RAGGI.y:
		for x in RAGGI.x:
			var s := Vector2((x + 0.5) / RAGGI.x, (y + 0.5) / RAGGI.y) * dim
			var o := cam.project_ray_origin(s)
			var v := cam.project_ray_normal(s)
			var q := PhysicsRayQueryParameters3D.create(o, o + v * 45.0, MURI)
			var h: Dictionary = sp.intersect_ray(q)
			raggi.append([o, v, h.position if h else o + v * 45.0, h.normal if h else Vector3.ZERO])
	var tab: Array = []
	for l: Light3D in livello.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree() or l.light_energy <= 0.0001:
			continue
		var f: float = LuciBianche.call(&"_fattore_di", l)
		var lum := l.light_color.srgb_to_linear().get_luminance() * l.light_energy * f
		var sup := 0.0
		var aria := 0.0
		for r: Array in raggi:
			if r[3] != Vector3.ZERO:
				var a: Vector2 = _arriva(l, r[2])
				if a.x > 0.0:
					var verso: Vector3 = l.global_basis.z if l is DirectionalLight3D else (l.global_position - (r[2] as Vector3)).normalized()
					var c := maxf((r[3] as Vector3).dot(verso), 0.0) * a.x
					if c > 0.0001 and not _coperta(sp, l, r[2] + (r[3] as Vector3) * 0.03):
						sup += c
			var lungo: float = (r[0] as Vector3).distance_to(r[2])
			for k in PASSI:
				var m: Vector3 = r[0] + r[1] * lungo * (k + 0.5) / PASSI
				var b: Vector2 = _arriva(l, m)
				if b.x > 0.0005 and (k % 3 != 0 or not _coperta(sp, l, m)):
					aria += b.x * lungo / PASSI
		sup *= lum * ALBEDO / raggi.size()
		aria *= lum * l.light_volumetric_fog_energy * DENSITA * 0.25 / raggi.size()
		tab.append([sup + aria, sup, aria, l])
	tab.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var tot := Vector2.ZERO
	for t in tab:
		tot += Vector2(t[1], t[2])
	print("CAMERA %d: superfici %.4f, aria %.4f, %d lampade" % [quale, tot.x, tot.y, tab.size()])
	for t: Array in tab.slice(0, 16):
		var l: Light3D = t[3]
		print("   %5.1f%%  sup %.5f aria %.5f  %s  a %s  energia %.2f nebbia %.2f colore %s portata %.1f%s" % [100.0 * t[0] / maxf(tot.x + tot.y, 1e-6), t[1], t[2], livello.get_path_to(l),
				l.global_position.snapped(Vector3.ONE * 0.1), l.light_energy, l.light_volumetric_fog_energy, l.light_color.to_html(false),
				(l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range if l is SpotLight3D else 0.0, " ombra" if l.shadow_enabled else ""])


## Quanto arriva di [param l] nel punto (x), come lo calcola il motore: distanza e cono.
func _arriva(l: Light3D, dove: Vector3) -> Vector2:
	if l is DirectionalLight3D:
		return Vector2(1.0, 0.0)
	var portata := (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range if l is SpotLight3D else 0.0
	var d := l.global_position.distance_to(dove)
	if d >= portata:
		return Vector2.ZERO
	var nd := pow(d / portata, 4.0)
	nd = maxf(1.0 - nd, 0.0)
	var a := nd * nd * pow(maxf(d, 0.05), -((l as OmniLight3D).omni_attenuation if l is OmniLight3D else (l as SpotLight3D).spot_attenuation))
	if l is SpotLight3D:
		var s := l as SpotLight3D
		var bordo := cos(deg_to_rad(s.spot_angle))
		var c := (dove - l.global_position).normalized().dot(-l.global_basis.z)
		if c <= bordo:
			return Vector2.ZERO
		a *= 1.0 - pow(maxf(0.0001, (1.0 - c) / (1.0 - bordo)), s.spot_angle_attenuation)
	return Vector2(a, 0.0)


func _coperta(sp: PhysicsDirectSpaceState3D, l: Light3D, da: Vector3) -> bool:
	if not l.shadow_enabled:
		return false
	var a := l.global_position if not l is DirectionalLight3D else da + l.global_basis.z * 40.0
	var h: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(da, a, MURI))
	return not h.is_empty() and (h.position as Vector3).distance_to(a) > 0.25
