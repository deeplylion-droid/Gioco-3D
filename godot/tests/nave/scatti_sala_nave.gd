extends "res://tests/nave/parti_sala.gd"
## Scatti della sala con la nave viva. Uso (dalla radice): tools/scatto_sicuro.sh res://tests/nave/scatti_sala_nave.gd <cartella> \
##   nome,vista,u,lampo,forza[,opzioni+...] ...
## u da -1 a 1 (come pende); lampo 0-1; opzioni: prima (la 0.6.1), alto (lampo dall'alto invece che radente), basso (preset),
## fiato (il mare trattiene il fiato), buio (dopo il blackout).
const VISTE := {
	"ingresso": [Vector3(0.0, 1.6, 18.6), Vector3(-8.0, 2.2, -4.0)],
	"ovest": [Vector3(-14.5, 1.6, 12.5), Vector3(-20.0, 1.55, 3.0)],
	"oblo": [Vector3(-18.2, 1.6, 9.9), Vector3(-20.07, 1.5, 9.0)],
	"fila": [Vector3(-16.8, 1.6, 11.6), Vector3(-20.0, 1.5, 6.4)],
	"vasca": [Vector3(-8.0, 1.6, 9.5), Vector3(-15.0, 0.2, 0.0)],
	"riva": [Vector3(-12.2, 1.62, -6.4), Vector3(-7.6, 0.0, -8.6)],
	"riva2": [Vector3(-11.8, 1.62, -3.4), Vector3(-6.6, 0.0, -6.4)],
	"onda": [Vector3(6.8, 1.62, 9.0), Vector3(-1.5, 3.6, -5.0)],
	"buco": [Vector3(1.2, 1.6, 7.6), Vector3(-3.0, 4.6, -8.0)],
	"conca": [Vector3(4.6, 1.75, 5.4), Vector3(-1.0, -1.2, -5.0)],
	"pavimento": [Vector3(3.0, 1.6, 17.5), Vector3(-6.0, 0.0, 3.0)],
	"r3": [Vector3(5, 1.6, -10.5), Vector3(14.66, 0.73, -13.09)],
	"r4": [Vector3(-14.3, 1.6, -3.8), Vector3(-4.34, 0.73, -4.67)],
	"pulci": [Vector3(9.4, 1.6, -9.7), Vector3(10.3, 0.0, -11.4)],
	"vicino": [Vector3(-19.0, 1.62, 9.25), Vector3(-20.07, 1.52, 9.0)],
	"spiaggia": [Vector3(-10.8, 1.6, -1.0), Vector3(-6.0, 1.2, -6.0)],
	"lama": [Vector3(-10.6, 1.62, -7.4), Vector3(-8.2, 0.0, -8.4)],
	"su": [Vector3(3.0, 1.62, 8.0), Vector3(-2.0, 9.0, -4.0)],
	"fiato": [Vector3(3.6, 1.6, 6.6), Vector3(-5.5, 2.6, -4.0)],
}
var _attese := 14


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[1]
	DirAccess.make_dir_recursive_absolute(out)
	Grafica.salva_su_disco = false
	Grafica.applica_preset("alto")
	Grafica.imposta("antialiasing", 2)
	GameState.imposta_luci(GameState.Luci.PRIMA_DEL_RISVEGLIO)
	leggera = OS.get_environment("LEGGERA") != ""
	for riga in a.slice(2):
		viste.append(VISTE[riga.split(",")[1]])
	_attese = 5 if leggera else 14
	monta()
	print("montata, MB ", OS.get_static_memory_usage() / 1048576)
	for i in 12:
		await get_tree().process_frame
	look.tempesta.automatica = false
	for riga in a.slice(2):
		await _scatto(out, riga.split(","))
	print("memoria massima del processo %d MB" % (OS.get_static_memory_peak_usage() / 1048576))
	get_tree().quit()


func _scatto(out: String, c: PackedStringArray) -> void:
	var op := c[5].split("+") if c.size() > 5 else PackedStringArray()
	var prima := op.has("prima")
	Grafica.applica_preset("basso" if op.has("basso") else "alto")
	GameState.imposta_luci(GameState.Luci.BLACKOUT if op.has("buio") else GameState.Luci.PRIMA_DEL_RISVEGLIO)
	var viva := look.find_child("SalaNave", true, false) as SalaNave
	viva.process_mode = Node.PROCESS_MODE_INHERIT
	var o := look._sala.find_child("sala_obloi", true, false) as MeshInstance3D
	if prima:
		Nave.attiva = false
		Nave.riparti()
	else:
		Nave.imposta_forza(float(c[4]), 0.0)
		Nave.ferma_a(float(c[2]))
	for i in o.mesh.get_surface_count():
		var m := o.get_surface_override_material(i)
		if m is ShaderMaterial and (m as ShaderMaterial).shader == SalaNave.OBLO:
			o.set_meta("vetro", [i, m])
	var v: Array = o.get_meta("vetro")
	o.set_surface_override_material(v[0], null if prima else v[1])
	Nave.pioggia_dentro = not prima
	Nave.zona = null if prima else viva.zona
	viva.zona.fredda = op.has("freddo")
	Nave.aria = 0.0 if prima else 0.5
	Nave.aria_vicina._quanta = Nave.aria
	Nave.ritmo = 0.0 if op.has("fiato") else 1.0
	inquadra(VISTE[c[1]][0], VISTE[c[1]][1])
	var lampo := float(c[3])
	var t := look.tempesta
	var az := -PI * 0.5 + 0.25
	# (la tempesta la disegna TempestaNave: ferma su un istante, col respiro della luna a metà)
	var alto := prima or op.has("alto")
	t.ferma(lampo, az if lampo > 0.0 else TempestaNave.LUNA_NORD, 0.5)
	if lampo > 0.0 and not alto:
		RegiaLuce.tempesta.direzione = TempestaNave._verso(az, deg_to_rad(21.0))
	# «fiato»: la scena vera, con una lei finta (una luce rosa) alla fossa. «onda3.0»: la grande onda a 3 secondi dal vuoto.
	var f_mare: FiatoDelMare = null
	var rosa: OmniLight3D = null
	if op.has("fiato"):
		rosa = OmniLight3D.new()
		radice.add_child(rosa)
		rosa.global_position = Vector3(-6.5, 1.5, -2.5)
		rosa.look_at(cam.global_position, Vector3.UP, true)
		rosa.light_color = Color(1.0, 0.45, 0.75)
		rosa.light_energy = 5.0
		rosa.omni_range = 11.0
		rosa.shadow_enabled = true
		rosa.light_volumetric_fog_energy = 2.0
		f_mare = FiatoDelMare.new()
		f_mare.lei = rosa
		f_mare.sguardo_da_se = false
		get_tree().root.add_child(f_mare)
		f_mare.global_position = Vector3(cam.global_position.x, -1.0, cam.global_position.z - 6.0)
	# «dito»: il viso sull'oblò a z 9; «palmo»: pulito con la mano; «muri»: i muri che piangono, al massimo
	viva.vetri.mat.set_shader_parameter("disegno", (1.0 if op.has("dito") else (0.45 if op.has("dito_a_meta") else 0.0)))
	viva.vetri.mat.set_shader_parameter("disegno_dove", Vector3(-20.07, 1.52, 9.0) if op.has("dito") or op.has("dito_a_meta") else Vector3.ONE * 1e6)
	viva.vetri.mat.set_shader_parameter("condensa", 0.75 if op.has("palmo") else 0.16)
	if op.has("palmo"):
		for k in 9:
			viva.vetri.pulisci(Vector3(-20.07, 1.45 + k * 0.022, 8.86 + k * 0.035), 0.07)
	Nave.bagnato = 0.8 if op.has("muri") else 0.0
	# «ombra»: la cosa sulla cupola (solo ombra), da guardare con un lampo dall'alto
	var cosa: Node3D = null
	for o_ in op:
		if o_.begins_with("striscia"):   # «striscia1.3»: a 1,3 secondi
			cosa = SalaNave._cosa_fuori()
			viva.add_child(cosa)
			cosa.visible = true
			SalaNave.striscia(cosa, float(o_.trim_prefix("striscia")) / SalaNave.OMBRA_S)
	if op.has("ombra"):
		cosa = SalaNave._cosa_fuori()
		viva.add_child(cosa)
		SalaNave.striscia(cosa, 0.45)
		cosa.visible = true   # (parti_sala spegne quello che entra)
	Nave._onda_t = NAN
	viva.onda.set_process(true)
	viva.onda._t = 60.1
	for o_ in op:
		if o_.begins_with("onda"):
			Nave._onda_t = float(o_.trim_prefix("onda"))
			Nave._onda_lato = 1
			viva.onda.lancia(Vector3(cam.global_position.x, 0.0, cam.global_position.z))
			viva.onda._t = maxf(Nave._onda_t - 0.5, 0.0)
			viva.onda.arrivata = OndaSala.CORSA if viva.onda._t > 2.3 else 0.0
			viva.onda._lama.visible = true
			Nave.ferma(Nave.tempo + Nave._onda_t)     # (l'orologio va avanti con l'onda: gli scatti a 0,1 s sono un filmato)
			viva.onda._process(0.0)
			viva.onda.set_process(false)
	for i in _attese:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var f := out.path_join(c[0] + ".jpg")
	get_viewport().get_texture().get_image().save_jpg(f, 0.9)
	print("salvato ", f)
	if cosa:
		cosa.free()
	if f_mare:
		f_mare.free()
		rosa.free()
