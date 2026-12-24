extends Node
## CI: {"nome": "Superfici: strati interi e neutri, ricette, zone, piani, spigoli"}
## La biblioteca delle superfici: strati interi e neutri, ricette giuste, zone, piani, spigoli.
##   godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/materiali/test_superfici.gd

var _errori := 0


func _ready() -> void:
	_strati()
	_ricette()
	_zone()
	_spigoli()
	print("SUPERFICI: ", "TUTTO BENE" if _errori == 0 else "%d ERRORI" % _errori)
	get_tree().quit(1 if _errori else 0)


func _v(ok: bool, testo: String) -> void:
	if not ok:
		_errori += 1
		printerr("ERRORE  ", testo)


func _strati() -> void:
	for i in Superfici.STRATI.size():
		for q in ["a", "b"]:
			var im: Image = load("%s%s_%02d.res" % [Superfici.CARTELLA, q, i])
			_v(im and im.get_width() == 1024 and im.has_mipmaps() and im.get_format() == Image.FORMAT_BPTC_RGBA, "strato %s %d" % [q, i])
			if q == "a" and im:
				# il livello piu' piccolo della piramide e' la media: il colore dello strato dev'essere neutro (0,5 sRGB)
				var n := im.get_mipmap_offset(7)   # 8 x 8
				var p := Image.create_from_data(8, 8, false, im.get_format(), im.get_data().slice(n, n + 64))
				p.decompress()
				var c := Color(0, 0, 0)
				for y in 8:
					for x in 8:
						c += p.get_pixel(x, y).srgb_to_linear() / 64.0
				_v(maxf(absf(c.r - 0.214), maxf(absf(c.g - 0.214), absf(c.b - 0.214))) < 0.035, "colore non neutro: %s %s" % [Superfici.STRATI[i], c])


func _ricette() -> void:
	for nome in Superfici.STRATI + Array(Superfici.RICETTE.keys(), TYPE_STRING, "", null):
		var m := Superfici.materiale(nome)
		_v(m != null, "ricetta senza materiale: " + nome)
		_v(Superfici.passo(nome) != &"", "senza passo: " + nome)
		var parametri := {}
		for u in m.shader.get_shader_uniform_list():
			parametri[u["name"]] = true
		for k in Superfici.ricetta(nome):
			_v(k in ["strato", "sotto", "passo", "vasca"] or parametri.has(k), "%s: lo shader non ha il parametro %s" % [nome, k])
	_v(Superfici.materiale("cemento", "a") == Superfici.materiale("cemento", "a"), "stesso nome e zona: stesso materiale")
	_v(Superfici.materiale("cemento", "a") != Superfici.materiale("cemento", "b"), "zone diverse: materiali diversi")
	_v(Superfici.materiale("che_non_c_e") == null, "nome sconosciuto: null")
	Superfici.NUOVE = false
	_v(Superfici.materiale("cemento") == null, "NUOVE spento: null")
	Superfici.NUOVE = true


func _zone() -> void:
	var prima := Superfici.materiale("cemento", "z")
	Superfici.marea("z", [1.0, 0.5])
	var dopo := Superfici.materiale("intonaco", "z")
	for m in [prima, dopo]:
		_v(m.get_shader_parameter("marea") == Vector4(1.0, 0.5, -1000, -1000), "la marea arriva a chi c'era e a chi nasce dopo")
	_v(Superfici.materiale("cemento", "a").get_shader_parameter("marea") == null, "la marea resta nella sua zona")
	var mi := MeshInstance3D.new()
	mi.mesh = Superfici.scatola(Vector3.ONE)
	add_child(mi)
	Superfici.piani(mi, [-9.05, 0.0])
	_v(mi.get_instance_shader_parameter("piani") == Vector4(-9.05, 0, 0, 0), "piani")
	mi.queue_free()


func _spigoli() -> void:
	var a := Superfici.scatola(Vector3(2, 1, 0.5)).surface_get_arrays(0)
	var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	_v(c.size() == a[Mesh.ARRAY_VERTEX].size() * 4 and c.size() == 36 * 4, "scatola: 36 vertici con CUSTOM0")
	var piani_ := 0
	for i in range(0, c.size(), 4):
		_v(c[i + 3] == 1.0, "bandiera dei bordi")
		for j in 3:
			_v(c[i + j] >= 0.0, "una scatola non ha angoli rientranti")
			piani_ += int(c[i + j] == 9.0)
	_v(piani_ == 36, "la diagonale di ogni faccia e' in piano (%d)" % piani_)
