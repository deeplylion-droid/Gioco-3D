extends "res://tests/tecnici/scatti.gd"
## Scatti del deposito dei premi (e della parete ovest del magazzino) dagli occhi del giocatore, con gli ambienti tecnici ma
## senza la sala. Uso: come scatti.gd: scatti_deposito.gd <cartella> <viste|tutte> [furto=1] [aperta=1] [accovacciato=1] [attesa=14]
## Coordinate del mondo, piedi e dove guarda.

const F := DepositoPremi.PIANO
const DEP := {
	"bocca": [Vector3(-14.9, 0, 27.0), Vector3(-18.2, 1.0, 28.8)],
	"ladro": [Vector3(-15.0, 0, 23.4), Vector3(-17.2, 0.7, 28.4)],
	"lift_su": [Vector3(-15.0, 0, 23.6), Vector3(-18.2, 1.1, 21.4)],
	"arrivo": [Vector3(-25.2, F, 28.8), Vector3(-26.4, F + 1.2, 25.5)],
	"canyon_a": [Vector3(-26.1, F, 27.4), Vector3(-26.2, F + 1.5, 24.8)],
	"canyon_b": [Vector3(-25.9, F, 26.0), Vector3(-29.6, F + 1.4, 26.1)],
	"canyon_c": [Vector3(-28.8, F, 26.4), Vector3(-29.0, F + 1.3, 30.0)],
	"sala": [Vector3(-30.6, F, 29.3), Vector3(-36.0, F + 1.6, 25.4)],
	"muro": [Vector3(-35.9, F, 29.0), Vector3(-36.6, F + 1.3, 25.8)],
	"buco": [Vector3(-35.2, F, 27.9), Vector3(-36.2, F + 0.7, 25.2)],
	"lui": [Vector3(-34.75, F, 26.6), Vector3(-36.6, F + 1.6, 26.3)],
	"fronte": [Vector3(-35.1, F, 26.6), Vector3(-36.6, F + 1.62, 26.3)],
	"fronte_basso": [Vector3(-34.6, F, 28.8), Vector3(-36.6, F + 1.1, 28.6)],
	"entrata": [Vector3(-29.6, F, 29.1), Vector3(-36.6, F + 1.7, 27.4)],
	"pinza": [Vector3(-32.4, F, 28.3), Vector3(-32.95, F + 1.2, 29.8)],
	"argano": [Vector3(-32.6, F, 22.0), Vector3(-33.5, F + 1.2, 20.6)],
	"covo": [Vector3(-37.6, F, 26.4), Vector3(-42.4, F + 1.0, 23.6)],
	"tessere": [Vector3(-41.7, F, 26.4), Vector3(-43.2, F + 1.58, 26.0)],
	"prove": [Vector3(-40.0, F, 27.9), Vector3(-41.3, F, 27.2)],
	"conta": [Vector3(-33.3, F, 21.3), Vector3(-32.9, F + 0.7, 25.35)],
	"cerca": [Vector3(-34.7, F, 21.4), Vector3(-32.0, F + 1.0, 23.0)],
	"cerca_vista": [Vector3(-33.3, F, 21.3), Vector3(-32.9, F + 0.7, 25.35)],
	"scatole": [Vector3(-40.5, F, 28.9), Vector3(-40.5, F + 0.5, 30.1)],
	"foglio": [Vector3(-38.2, F, 22.7), Vector3(-36.9, F + 1.42, 22.75)],
	"nord": [Vector3(-36.1, F, 21.4), Vector3(-30.0, F + 1.2, 22.4)],
	"canyon_n": [Vector3(-30.0, F, 21.5), Vector3(-27.0, F + 1.4, 22.4)],
	"lift_giu": [Vector3(-23.6, F, 23.2), Vector3(-20.0, F + 1.2, 21.4)],
}


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var cartella := a[1]
	var viste := PackedStringArray(DEP.keys()) if a[2] == "tutte" else a[2].split(",")
	for x in a.slice(3):
		opz[x.get_slice("=", 0)] = x.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(cartella)
	await prepara_leggera(viste.has("bocca") or viste.has("ladro") or viste.has("lift_su"))
	var d := DepositoARichiesta.new()
	d.name = "Deposito"
	get_tree().current_scene.add_child(d)
	GameState.imposta_luci(GameState.Luci.BLACKOUT)
	for i in 200:
		if AttesaZone.e_pronta(DepositoARichiesta.ZONA):
			break
		GameState.snapshot["order"] = 150
		await get_tree().process_frame
	if opz.get("furto", "0") == "1":
		d.tessera.stato = TesseraRubata.Stato.RUBATA
		d.tessera._concilia()
	if opz.get("aperta", "0") == "1":
		d.stanza.premi.load_state({"risolta": true})
	for v in viste:
		var q: Array = DEP[v]
		p.teleport(q[0], 0.0, 0.0)
		var o: Vector3 = q[0] + Vector3.UP * p.stand_eye_height
		var g: Vector3 = (q[1] as Vector3) - o
		p.set_look(atan2(-g.x, -g.z), atan2(g.y, Vector2(g.x, g.z).length()))
		if v in ["conta", "cerca", "cerca_vista"]:
			var c := (d.stanza.get_node(^"ContaDeposito") as ContaDeposito).conta
			d.stanza.premi.spegni(true)
			d.stanza.covo.spegni()
			d.tessera.stato = TesseraRubata.Stato.RIPRESA
			for i in 400:
				await get_tree().physics_frame
				if c.fase == ContaLei.Fase.CONTA and c._nota >= 1:
					break
			await _frames(20)
			if v != "conta":
				c._comincia_a_cercare(p)
				await _frames(75)
		elif v == "ladro":
			d.tessera.stato = TesseraRubata.Stato.DA_RUBARE
			await _frames(6)
			d.tessera._ruba(p)
			await _frames(30)
		elif v == "lui":
			# (lui com'è dopo che ti sei voltato: gli occhi spenti fra gli altri accesi)
			var w: ParetePeluche = d.stanza.premi.parete
			w._spegni()
			w._da_quanto = -1000.0
			var io := w.bambino.global_position
			p.teleport(Vector3(-34.75, F, clampf(io.z + 0.35, 23.6, 29.4)), 0.0, 0.0)
			p.look_at_point(io + Vector3.UP * 0.55)
			await _frames(5)
		else:
			await _frames(int(opz["attesa"]))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cartella + "/" + v + ".jpg", 0.93)
		print("scatti ", v)
	get_tree().quit()


## Senza le pompe (llvmpipe non ci sta in memoria): l'ambiente dei tecnici, il giocatore e, se serve, il raccordo.
func prepara_leggera(raccordo: bool) -> void:
	Game.pause_on_focus_loss = false
	GameState.save_to_disk = false
	Grafica.salva_su_disco = false
	Grafica.applica_preset(opz["preset"])
	var scena := Node3D.new()
	scena.name = "Prova"
	get_tree().root.add_child(scena)
	get_tree().current_scene = scena
	var intera := (load(SCENA) as PackedScene).get_state()
	var we := WorldEnvironment.new()
	for i in intera.get_node_count():
		if intera.get_node_type(i) == &"WorldEnvironment":
			for k in intera.get_node_property_count(i):
				if intera.get_node_property_name(i, k) == &"environment":
					we.environment = intera.get_node_property_value(i, k)
	scena.add_child(we)
	tec = Node3D.new()
	tec.name = "Tecnici"
	tec.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -9.05, 1.36))
	# (locale -> mondo: x = -z, z = x + 1,36)
	tec.basis = Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	scena.add_child(tec)
	if raccordo:
		var amb := Node3D.new()
		amb.name = "Ambienti"
		tec.add_child(amb)
		var r := (load("res://scenes/tecnici/raccordo.tscn") as PackedScene).instantiate() as Node3D
		r.name = "Raccordo"
		amb.add_child(r)
		# (le lampade del modello sono in watt: qui come le mette tecnici.gd nel gioco)
		for l: Light3D in r.find_children("LUCE_*", "Light3D", true, false):
			l.light_energy = 2.0
			l.light_color = Color(1.0, 0.12, 0.06)
			if l is OmniLight3D:
				(l as OmniLight3D).omni_range = 8.0
	p = PLAYER.instantiate()
	p.name = "Player"
	p.position = Vector3(-15.0, 0.02, 26.0)
	scena.add_child(p)
	var hud := p.get_node_or_null(^"HUD")
	if hud:
		hud.visible = false
	await _frames(4)
