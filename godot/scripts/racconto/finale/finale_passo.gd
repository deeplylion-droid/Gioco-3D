extends Node3D
## F9 «Finale, passo per passo»: la stanza dopo il portello da sola, col giocatore vero. I tasti 1-9 fanno partire dalle fasi dopo.
## Riga di comando per prove e scatti: -- fase=barca cartella=/tmp/scatti

const FASI_TASTI: Array[StringName] = [&"girata", &"foglio", &"girotondo", &"giu", &"barca", &"foto", &"culla", &"quiete", &"mani", &"tocchi", &"flash"]
## Da dove si parte (menu di prova).
static var da := &"girata"

var finale: FinaleCulla


func _ready() -> void:
	_stanza()
	finale = FinaleCulla.nuovo()
	finale.conta = false     # (da F9 si guarda: la foto di una partita nuova resta la prima)
	add_child(finale)
	finale.finito.connect(func(): if OS.get_cmdline_user_args().is_empty(): _torna())
	_via.call_deferred()


func _via() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	(get_node(^"Player") as Player).teleport(Vector3(0, 0.02, -2.2), PI if da == &"girata" else 0.0)
	finale.parti(da)


func _torna() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/menu_principale.tscn")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_1 and e.keycode <= KEY_9:
		da = FASI_TASTI[e.keycode - KEY_1]
		get_tree().reload_current_scene()


func _stanza() -> void:
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.55, 0.72)
	env.ambient_light_energy = 0.045
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.ssr_enabled = true
	amb.environment = env
	add_child(amb)
	var m := FinaleCulla.MEZZA
	var f := FinaleCulla.FONDO
	var h := FinaleCulla.ALTA
	var i := FinaleCulla.INIZIO
	var c0 := 1.4
	for s: Array in [
			[Vector3(m * 2 + 0.4, 0.2, f + 0.4), Vector3(0, -0.1, -f / 2), "cemento_bagnato"], [Vector3(m * 2 + 0.4, 0.2, f + 0.4), Vector3(0, h + 0.1, -f / 2), "mosaico"],
			[Vector3(0.2, h, f - i), Vector3(-m - 0.1, h / 2, -(f + i) / 2), "mosaico"], [Vector3(0.2, h, f - i), Vector3(m + 0.1, h / 2, -(f + i) / 2), "mosaico"],
			[Vector3(m - c0, h, i), Vector3(-(m + c0) / 2, h / 2, -i / 2), "mosaico"], [Vector3(m - c0, h, i), Vector3((m + c0) / 2, h / 2, -i / 2), "mosaico"],
			[Vector3(m * 2, h, 0.2), Vector3(0, h / 2, -f - 0.1), "mosaico"], [Vector3(m * 2, h, 0.2), Vector3(0, h / 2, 0.1), "mosaico"]]:
		var b := StaticBody3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = Superfici.scatola(s[0])
		var mat: Material = Superfici.materiale(s[2], "finale", {"tinta": Color(0.34, 0.40, 0.38), "fuga": Color(0.12, 0.13, 0.12), "lucido": -0.12} if s[2] == "mosaico" else {})
		if mat:
			mi.material_override = mat
		b.add_child(mi)
		var c := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = s[0]
		c.shape = bx
		b.add_child(c)
		b.position = s[1]
		add_child(b)
