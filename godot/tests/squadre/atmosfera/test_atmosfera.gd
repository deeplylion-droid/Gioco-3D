extends Node
## CI: {"nome": "Atmosfera: zone della nave, pulci di mare, viso sul vetro, cono di luce, muri che si bagnano piano"}
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/squadre/atmosfera/test_atmosfera.gd

var _ok := 0
var _no := 0
var mondo: Node3D
var cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_to_disk = false
	Nave.attiva = true
	mondo = Node3D.new()
	add_child(mondo)
	cam = Camera3D.new()
	mondo.add_child(cam)
	cam.make_current()
	await _zone()
	await _pulci()
	await _viso()
	await _fascio()
	await _corda()
	await _velo_e_teli()
	print("RISULTATO: %d controlli ok, %d falliti" % [_ok, _no])
	get_tree().quit(1 if _no > 0 else 0)


func _zone() -> void:
	print("Le zone del capitolo")
	# (senza il giocatore vero: la geometria della zona e quello che dice a Nave)
	var z := (load("res://innesti/sala/20_atmosfera_zone.tscn") as PackedScene).instantiate() as Node3D
	mondo.add_child(z)
	for c: Array in ZoneCapitolo.ZONE:
		for n: ZonaNave in z.find_children("*", "ZonaNave", true, false):
			if n.contiene((c[1] as AABB).get_center()):
				Nave.entra_in_zona(n, true)
			else:
				Nave.esce_da_zona(n)
		check(Nave.zona and Nave.zona.id == c[0] and is_equal_approx(Nave.forza, c[2]) and is_equal_approx(Nave.bagnato, c[5]),
				"%s: la sua tempesta e i suoi muri" % c[0])
	var prima: float = Nave._bagnato_ora
	Nave.bagnato = 0.0
	await _passi(30)
	check(Nave._bagnato_ora < prima and Nave._bagnato_ora > prima - 0.1, "i muri si asciugano piano, non di colpo")
	z.free()
	check(Nave.zona == null, "tolte le zone, nessuna resta")


func _pulci() -> void:
	print("Le pulci di mare")
	cam.global_position = Vector3(0, 1.6, 3)
	var p := PulciDiMare.crea(Vector3.ZERO, Vector2(3, 3))
	mondo.add_child(p)
	await _passi(60)
	check(p.visible and p.multimesh.instance_count == PulciDiMare.QUANTE, "ci sono")
	var lei := Node3D.new()
	mondo.add_child(lei)
	lei.position = Vector3(8, 0, 0)
	var x0 := _media(p)
	Nave.richiamo_di = lei
	await _passi(90)
	Nave.richiamo_di = null
	check(_media(p) > x0 + 0.5, "quando lei viene corrono verso di lei (%.2f m)" % (_media(p) - x0))
	var fuori := 0
	for q in p._p:
		fuori += int(absf(q.x) > 1.501 or absf(q.y) > 1.501)
	check(fuori == 0, "mai fuori dalla loro zona")
	Preferenze.imposta(&"pulci", 0)
	await _passi(3)
	check(not p.visible, "l'opzione le toglie")
	Preferenze.imposta(&"pulci", 100)
	p.free()
	lei.free()


func _media(p: PulciDiMare) -> float:
	var s := 0.0
	for q in p._p:
		s += q.x
	return s / p._p.size()


func _viso() -> void:
	print("Il viso sul vetro")
	Regista.azzera()
	var v := Node3D.new()
	v.set_script(load("res://addons/grafica/nave/vetri_appannati.gd"))
	var m := ShaderMaterial.new()
	m.shader = load("res://addons/grafica/nave/oblo_mare.gdshader")
	v.set(&"mat", m)
	mondo.add_child(v)
	cam.look_at_from_position(Vector3(-15, 1.6, 9), Vector3(-20, 1.5, 9))
	await _passi(150)
	check(not bool(v.get(&"disegnato")), "da lontano niente")
	cam.look_at_from_position(Vector3(-18, 1.6, 9), Vector3(-20, 1.5, 9))
	await _passi(150)
	check(bool(v.get(&"disegnato")), "da vicino, guardandolo, il dito comincia")
	await _passi(320)
	check(is_equal_approx(float(m.get_shader_parameter("disegno")), 1.0), "e in cinque secondi finisce")
	check(bool(v.call(&"pulisci", Vector3(-20.07, 1.5, 9.0))) and not bool(v.call(&"pulisci", Vector3(-15, 1.5, 9.0))), "il palmo pulisce solo dove c'è un vetro")
	v.free()


func _fascio() -> void:
	print("Il cono di luce")
	var l := OmniLight3D.new()
	mondo.add_child(l)
	var f := Fascio.metti(l)
	await _passi(2)
	check(f.visible, "acceso con la lampada")
	l.light_energy = 0.0
	await _passi(2)
	check(not f.visible, "spento con lei")
	l.free()


func _corda() -> void:
	print("Una fila di lucine")
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.1, 1.0, 6.0)
	var a := ArrayMesh.new()
	a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
	m.mesh = a
	mondo.add_child(m)
	m.position = Vector3(0, 3, 0)
	var z := ZoneCapitolo.new()
	z._corda(m)
	z.free()
	Nave.imposta_forza(0.9, 0.0)
	Nave.ferma_a(1.0)
	await _passi(2)
	check(absf(m.global_position.z) < 0.02 and m.global_basis.get_euler().length() > 0.05, "gira attorno ai suoi attacchi, senza scorrere")
	Nave.riparti()
	m.free()


## Il velo sui muri si stende solo dove è bagnato, mai col preset basso; i teli del palco hanno la cerniera in alto.
func _velo_e_teli() -> void:
	print("Il velo sui muri e i teli del palco")
	var z := ZoneCapitolo.new()
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	mondo.add_child(m)
	z._piangi(m)
	Grafica.imposta("particelle", 2)
	Nave.bagnato = 0.5
	z._velo_dove_serve()
	check(m.material_overlay != null, "zona bagnata: il muro piange")
	Grafica.imposta("particelle", 0)
	z._velo_dove_serve()
	check(m.material_overlay == null, "preset basso: niente velo")
	Grafica.imposta("particelle", 2)
	Nave.bagnato = 0.0
	z._velo_dove_serve()
	check(m.material_overlay == null, "zona asciutta: niente velo")
	m.free()
	var arredo := Node3D.new()
	mondo.add_child(arredo)
	var q := MeshInstance3D.new()
	q.name = "Quinta"
	q.position = Vector3(8, 4, -14)
	arredo.add_child(q)
	z._vesti_show(arredo)
	z.free()
	Nave.imposta_forza(0.9, 0.0)
	Nave.ferma_a(1.0)
	await _passi(2)
	var su := q.global_transform * Vector3(0, 3.425, 0)
	var giu := q.global_transform * Vector3(0, -3.425, 0)
	check(su.distance_to(Vector3(8, 7.425, -14)) < 0.01, "la quinta sta attaccata alla sua asta")
	check(absf(giu.z + 14.0) < 0.01 and absf(giu.x - 8.0) > 0.03 and absf(giu.x - 8.0) < 0.13, "e in basso va di lato, tre-tredici centimetri (%.3f)" % absf(giu.x - 8.0))
	var orlo := INF
	for lato: float in [-1.15, 1.15]:
		orlo = minf(orlo, (q.global_transform * Vector3(lato, -3.425, 0)).y)
	check(orlo > 0.575 - 0.02, "l'orlo non entra nel palco (%.3f sotto)" % (0.575 - orlo))
	Nave.riparti()
	arredo.free()


func _passi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func check(vero: bool, cosa: String) -> void:
	if vero:
		_ok += 1
		print("  ok  ", cosa)
	else:
		_no += 1
		print("  NO  ", cosa)
