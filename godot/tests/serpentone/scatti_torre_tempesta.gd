extends Node
## La torre con la tempesta che entra: la sala della torre da sola, col cielo e i lampi della sala.
## Uso: ... --script res://tests/run.gd -- res://tests/serpentone/scatti_torre_tempesta.gd <cartella> [vista:lampo]...
## Viste: portone, su, giu, meta, fondo, vetro.

const VISTE := {
	"porta_occhi": [Vector3(21.2, 1.6, -15.0), Vector3(31.0, 0.6, -15.0)],
	"porta_sx": [Vector3(22.6, 1.6, -15.0), Vector3(27.0, -0.6, -20.5)],
	"porta_dx": [Vector3(22.6, 1.6, -15.0), Vector3(27.0, -0.6, -9.5)],
	"portone": [Vector3(21.6, 1.6, -15.0), Vector3(31.0, -4.0, -15.0)],
	"su": [Vector3(24.5, -1.2, -20.5), Vector3(31.5, 13.0, -14.0)],
	"giu": [Vector3(26.9, 1.6, -21.0), Vector3(31.0, -18.0, -15.2)],
	"meta": [Vector3(34.2, -7.4, -21.8), Vector3(29.5, 2.0, -12.0)],
	"fondo": [Vector3(35.2, -18.2, -17.5), Vector3(29.5, 4.0, -13.5)],
	"s0": [Vector3(36.8, -1.4, -19.5), Vector3(32.0, -8.5, -25.0)],
	"s1": [Vector3(37.0, -4.4, -9.0), Vector3(35.0, -10.5, -12.0)],
	"s2": [Vector3(25.6, -7.4, -9.6), Vector3(28.6, -13.0, -11.0)],
	"s3": [Vector3(25.4, -10.4, -19.5), Vector3(28.0, -16.5, -17.0)],
	"pozzo": [Vector3(36.0, -16.6, -11.5), Vector3(30.6, -19.6, -15.2)],
	"c15": [Vector3(35.0, -13.4, -19.4), Vector3(38.2, -16.5, -16.2)],
	"cvolo": [Vector3(38.2, -15.2, -15.6), Vector3(38.6, -18.8, -17.6)],
	"cfondo": [Vector3(37.3, -18.3, -12.4), Vector3(39.4, -18.4, -17.4)],
	"cgradini": [Vector3(36.6, -17.9, -14.6), Vector3(37.9, -18.3, -17.4)],
	"mast_scivolo": [Vector3(23.6, -8.9, -14.4), Vector3(27.2, -11.6, -18.6)],
	"mast_arrivo": [Vector3(23.3, -10.4, -19.0), Vector3(27.5, -11.3, -18.5)],
	"mast_vicino": [Vector3(26.3, -10.4, -18.9), Vector3(27.7, -11.5, -18.45)],
	"mast_imbocco": [Vector3(27.2, -10.4, -20.6), Vector3(27.65, -11.4, -18.5)],
	"balena": [Vector3(38.0, -18.4, -14.5), Vector3(28.4, -19.8, -23.4)],
	"balena_bocca": [Vector3(38.0, -18.4, -14.5), Vector3(38.6, -18.6, -18.0)],
	"giunto": [Vector3(25.8, -10.4, -19.4), Vector3(27.0, -10.5, -19.2)],
	"giunto2": [Vector3(25.3, -8.9, -20.6), Vector3(26.6, -9.4, -19.4)],
	"lampada": [Vector3(21.4, 6.2, -20.0), Vector3(20.24, 5.95, -20.6)],
	"lampada2": [Vector3(38.0, -15.6, -14.0), Vector3(39.9, -16.0, -15.0)],
	"csu": [Vector3(36.6, -18.0, -12.8), Vector3(31.0, 6.0, -16.0)],
	"vetro": [Vector3(26.9, -4.4, -9.5), Vector3(31.0, -3.6, -14.2)],
}


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	_vai.call_deferred()


func _vai() -> void:
	var a := OS.get_cmdline_user_args()
	var env: Environment = load("res://addons/grafica/sala/ambiente_sala.tres").duplicate()
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.ssao_enabled = false
	env.volumetric_fog_enabled = OS.has_environment("NEBBIA")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var torre: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	torre.inseguimento_scena = null
	torre.oblo_lei = false
	torre.lanterna = OS.has_environment("LANTERNA")
	add_child(torre)
	var temp := Tempesta.new()
	temp.name = "Tempesta"
	temp.automatica = false
	add_child(temp)
	var cam := Camera3D.new()
	cam.fov = 75
	cam.far = 600
	add_child(cam)
	cam.current = true
	await get_tree().physics_frame
	print("scatto pronti %d ms" % Time.get_ticks_msec())
	if OS.has_environment("PRESET"):
		Grafica.applica_preset(OS.get_environment("PRESET"))      # (si salva da solo in settings.cfg: dopo lo scatto va tolto)
	if OS.has_environment("SENZA_OMBRA"):
		# per trovare di chi è un'ombra: le luci (per numero) senza la loro; "elenco" le stampa
		var n := 0
		for luce: Light3D in find_children("*", "Light3D", true, false):
			if not luce.shadow_enabled:
				continue
			print("scatto luce %d %s %s pos %s r %s en %s" % [n, luce.name, luce.get_class(), luce.global_position, luce.get("spot_range") if luce is SpotLight3D else luce.get("omni_range"), luce.light_energy])
			if str(n) in OS.get_environment("SENZA_OMBRA").split(","):
				luce.shadow_enabled = false
			n += 1
	RenderingServer.render_loop_enabled = true
	temp.set_process(false)
	temp.cielo = env.sky.sky_material
	for x in a.slice(2):
		var c := x.split(":")
		var v: Array = _da_solo(torre, int(c[2]), float(c[3])) if c[0] == "auto" else VISTE.get(c[0], VISTE["portone"])
		var l := float(c[1])
		cam.look_at_from_position(v[0], v[1], Vector3.UP)
		temp.ferma(l, 2.2, 0.5)
		temp._process(0.0)
		if torre.tempesta_torre:
			torre.tempesta_torre.set_process(false)
			torre.tempesta_torre.forza = 0.8
			torre.tempesta_torre.mostra(l)
			if c[0] == "vetro" and torre.tempesta_torre._cadono.is_empty():
				torre.tempesta_torre.cedi(Vector3(26.9, -6.0, -9.5))
				var n: Node3D = torre.tempesta_torre._cadono[0]["nodo"]
				n.position.y = -3.6
				n.rotation = Vector3(1.0, 0.4, 0.5)
		if c.size() > 2 and c[2].begins_with("n"):
			# la conta fino al colpo n: "c15:0:n8"
			var ct := torre.conta_nodo
			if ct == null:
				ct = ContaTorre.new()
				ct.torre = torre
				torre.add_child(ct)
				torre.conta_nodo = ct
				ct.set_physics_process(false)
				ct.comincia()
				for d in ct._luci:
					if d["piano"] == 10:
						print("scatto vicino alla bocca: ", d.values()[0], " ", (d.values()[0] as Node3D).global_position)
			while ct.n < int(c[2].substr(1)):
				ct.n += 1
				ct._batti()
			for i in 14:
				await get_tree().process_frame
		elif c[0] == "mano":
			# la mano che bussa: "mano:lampo:vasca:secondi"; dagli occhi di chi è sulla pedana dopo
			var k := int(c[2])
			var sc := torre.scarichi_torre
			var prova: Node = load("res://tests/squadre/torre/test_scarichi.gd").new()
			prova.torre = torre
			prova.sc = sc
			var occhi: Vector3 = prova._dove_si_vede(k, SalaTorre.b(torre.dati["checkpoint"][k + 1]["pos"])) + Vector3.UP * 1.6
			prova.free()
			if GameState.player == null:
				var gioc: Player = load("res://scenes/player/player.tscn").instantiate()
				add_child(gioc)
				gioc.set_physics_process(false)
				gioc.visible = false
				for h in gioc.find_children("*", "CanvasLayer", true, false):
					h.visible = false
				GameState.luci = GameState.Luci.BLACKOUT
				await get_tree().physics_frame
			GameState.player.global_position = occhi - Vector3.UP * 1.6
			cam.current = true
			var ac: AcquaDiLei = sc.vasche[k]["acqua"]
			if ac.fase == AcquaDiLei.Fase.LONTANA:
				sc.set_physics_process(false)
				GameState.player.set_physics_process(true)
				for z in 240:
					await get_tree().physics_frame
					if GameState.player.is_on_floor():
						break
				sc._bussa(k)
				print("scatto mano: bussate ", sc.bussate, " puo ", ac.puo_venire(), " a terra ", GameState.player.is_on_floor(), " pos ", GameState.player.global_position, " luci ", GameState.luci, " fase ", ac.fase)
				if sc.bussate.is_empty():
					get_tree().quit(1)
					return
				RenderingServer.render_loop_enabled = false
			while ac.fase != AcquaDiLei.Fase.ESCE and ac.fase != AcquaDiLei.Fase.SU:
				await get_tree().physics_frame
			while ac._t < float(c[3]) and ac.fase != AcquaDiLei.Fase.SCENDE:
				await get_tree().physics_frame
			RenderingServer.render_loop_enabled = true
			var bo: Marker3D = sc.vasche[k]["bordo"]
			cam.fov = 16.0 if c.size() > 4 else 62.0
			cam.look_at_from_position(occhi, bo.global_position, Vector3.UP)
			if c.size() > 4 and c[4] == "sotto":
				# da sotto la vasca: non deve spuntare niente
				cam.fov = 62.0
				cam.look_at_from_position(bo.global_position + bo.global_basis.z * 2.6 + Vector3(0.0, -2.2, 0.0), bo.global_position + Vector3.DOWN * 0.6, Vector3.UP)
		elif torre.scarichi_torre and c.size() > 2:
			var sc := torre.scarichi_torre
			if c[0] == "pedana" or c[0] == "stacco":
				# "pedana:0:vasca:metri:x": dagli occhi, prima del salto sopra quella vasca, con lei che aspetta (x) o no
				var kk := int(c[2])
				var prova: Node = load("res://tests/squadre/torre/test_scarichi.gd").new()
				prova.torre = torre
				prova.sc = sc
				var meta: Vector3 = (sc.vasche[kk]["uscita"] as Node3D).global_position
				var da: Vector3 = prova._dove_si_vede(kk, SalaTorre.b(torre.dati["checkpoint"][kk]["pos"])) + Vector3.UP * 1.6 if c[0] == "pedana" \
						else SalaTorre.b(torre.dati["tratti"][kk]["a"]) + Vector3.UP * 1.25
				prova.free()
				cam.look_at_from_position(da, meta, Vector3.UP)
			sc.set_physics_process(false)
			sc.vasca = int(c[2])
			sc.s = float(c[3])
			sc.stato = ScarichiTorre.Stato.STA if c.size() > 4 else ScarichiTorre.Stato.SALE
			sc._battito = 0.8
			for z in 12:
				sc._mostra(0.1)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [a[1], x.replace(":", "_"), ""])
		print("scatto %d ms %s" % [Time.get_ticks_msec(), x])
	get_tree().quit()


## Una camera libera intorno al punto [param s] dello scarico [param i]: la direzione con più aria, a 3 m al massimo.
func _da_solo(torre: SalaTorre, i: int, s: float) -> Array:
	var q: Vector3 = torre.scarichi_torre.punto(i, s)
	var spazio := torre.get_world_3d().direct_space_state
	var meglio := [q + Vector3(0, 0, 0.6), q]
	var tanto := 0.0
	for k in 32:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 16.0)
		d.y = 0.15 if k < 16 else 0.6
		d = d.normalized()
		var h := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + d * 0.35, q + d * 3.4))
		var l: float = 3.0 if h.is_empty() else q.distance_to(h.position) - 0.4
		if l > tanto:
			tanto = l
			meglio = [q + d * l, q]
	return meglio
