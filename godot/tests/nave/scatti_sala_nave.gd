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
	"buco": [Vector3(1.2, 1.6, 7.6), Vector3(-3.0, 4.6, -8.0)],
	"conca": [Vector3(4.6, 1.75, 5.4), Vector3(-1.0, -1.2, -5.0)],
	"pavimento": [Vector3(3.0, 1.6, 17.5), Vector3(-6.0, 0.0, 3.0)],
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
	Nave.aria_vicina._quanta = 0.0 if prima else 0.5
	Nave.ritmo = 0.0 if op.has("fiato") else 1.0
	inquadra(VISTE[c[1]][0], VISTE[c[1]][1])
	var lampo := float(c[3])
	var t := look.tempesta
	var az := -PI * 0.5 + 0.25
	t._elevazione = deg_to_rad(66.0 if (prima or op.has("alto")) else 21.0)
	for i in _attese:
		t._imposta_direzione(az)
		t.luce.visible = lampo > 0.0
		t.luce.light_energy = t.energia_lampo * lampo
		t._imposta_parametri(lampo, 0.0)
		Nave.segna_lampo(lampo, Vector3(sin(az) * cos(t._elevazione), sin(t._elevazione), cos(az) * cos(t._elevazione)))
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var f := out.path_join(c[0] + ".jpg")
	get_viewport().get_texture().get_image().save_jpg(f, 0.9)
	print("salvato ", f)
