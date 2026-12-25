extends Node
## La saracinesca degli spogliatoi col getto vero e i litri che si hanno davvero, senza riempire sul posto (25 dicembre: con una tanica
## intera saliva al 70% e ricadeva). I casi: quanti litri ha il giocatore, come spruzza, e se torna alla vasca lava-piedi a riempire.
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/griglia/prova_saracinesca.gd
## Ogni caso anche coi numeri di prima (0,12 / 0,45), come controprova.

const DOVE := Vector3(10.3, 0, -17.6)
const VASCA := Vector3(9.7, 0, -14.6)
## Secondi per andare da DOVE alla vasca (3 m a 3,4 m/s, più girarsi e mirare).
const STRADA := 2.0
## nome -> [litri, secondi di getto, secondi di pausa fra un getto e l'altro, viaggi alla vasca, errore di mira (m)]
const CASI := {
	"tanica intera, getto continuo": [20.0, 99.0, 0.0, 0, 0.0],
	"tanica intera, a colpi di 1 s con 1 s di pausa": [20.0, 1.0, 1.0, 0, 0.0],
	"tanica intera, mira spostata di 20 cm": [20.0, 99.0, 0.0, 0, 0.2],
	"15 litri": [15.0, 99.0, 0.0, 0, 0.0],
	"mezza tanica, poi un viaggio": [10.0, 99.0, 0.0, 1, 0.0],
	"5 litri, poi un viaggio": [5.0, 99.0, 0.0, 1, 0.0],
	"mezza tanica, viaggio lento (8 s in più)": [10.0, 99.0, 0.0, -1, 0.0],
}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	var veri := Vector2.ZERO
	var ko := 0
	for giro in ["della scena", "di prima"]:
		for nome: String in CASI:
			get_tree().change_scene_to_file("res://scenes/interni/interni.tscn")
			await _f(15)
			get_tree().paused = false
			var l := get_tree().current_scene
			var p := GameState.player
			var porta := l.get_node(^"Meccanismi/Saracinesca") as Saracinesca
			veri = Vector2(porta.open_speed, porta.close_speed)
			if giro == "di prima":
				porta.open_speed = 0.12
				porta.close_speed = 0.45
			(l.get_node(^"Meccanismi/BloccoTornello") as Node).process_mode = Node.PROCESS_MODE_DISABLED
			p.input_enabled = true
			p.water_pack.set_equipped(true, false)
			var esito := await _caso(l, p, porta, CASI[nome])
			if giro == "della scena" and not esito[0]:
				ko += 1
			print("  %s  [%s %.2f/%.2f] %s: %s" % ["ok     " if esito[0] else "NO     ", giro, porta.open_speed, porta.close_speed, nome, esito[1]])
	print("RISULTATO: %d casi su %d non aprono coi numeri della scena" % [ko, CASI.size()])
	get_tree().quit(1 if ko > 0 else 0)


func _caso(l: Node, p: Player, porta: Saracinesca, c: Array) -> Array:
	var turbina := l.get_node(^"Meccanismi/TurbinaSaracinesca") as Turbine
	var massimo := [0.0]
	var storia := []
	p.water_pack.set_tank_amount(c[0])
	await _spruzza(p, turbina, porta, c, massimo)
	storia.append("finiti i litri a %.0f%%" % (porta.open_amount * 100.0))
	if int(c[3]) != 0 and not porta.is_open:
		await _aspetta(STRADA + (8.0 if int(c[3]) < 0 else 0.0), porta, massimo)
		var vasca := l.get_node(^"Acqua/VascaLavapiedi") as WaterTank
		p.teleport(VASCA, 0.0, 0.0)
		await _f(5)
		p.look_at_point(vasca.global_position + Vector3(0, -0.05, 0))
		Input.action_press(&"suck")
		for i in 300:
			await get_tree().physics_frame
			if p.water_pack.tank_amount >= 19.5:
				break
		Input.action_release(&"suck")
		storia.append("riempito a %.1f l, porta al %.0f%%" % [p.water_pack.tank_amount, porta.open_amount * 100.0])
		await _aspetta(STRADA, porta, massimo)
		storia.append("tornato, porta al %.0f%%" % (porta.open_amount * 100.0))
		await _spruzza(p, turbina, porta, c, massimo)
	# l'inerzia della turbina, poi basta
	for i in 60 * 25:
		if porta.is_open:
			break
		await get_tree().physics_frame
		massimo[0] = maxf(massimo[0], porta.open_amount)
	storia.append("massimo %.0f%%" % (massimo[0] * 100.0))
	if porta.is_open:
		await _f(120)
		storia.append("resta su" if porta.open_amount >= 1.0 else "RICADE")
	return [porta.is_open and porta.open_amount >= 1.0, ", ".join(storia)]


func _spruzza(p: Player, turbina: Turbine, porta: Saracinesca, c: Array, massimo: Array) -> void:
	p.teleport(DOVE, 0.0, 0.0)
	await _f(5)
	p.look_at_point(turbina.global_position + Vector3(0, 0.15, float(c[4])))
	var t := 0.0
	for i in 60 * 40:
		if porta.is_open or p.water_pack.tank_amount <= 0.05:
			break
		var giro := fmod(t, float(c[1]) + float(c[2]))
		if giro < float(c[1]):
			Input.action_press(&"spray")
		else:
			Input.action_release(&"spray")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		massimo[0] = maxf(massimo[0], porta.open_amount)
	Input.action_release(&"spray")


func _aspetta(s: float, porta: Saracinesca, massimo: Array) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame
		massimo[0] = maxf(massimo[0], porta.open_amount)


func _f(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
