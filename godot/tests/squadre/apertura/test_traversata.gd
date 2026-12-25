extends Node
## La traversata: dopo tutto torna com'era (materiali, luci, ambiente), anche se si interrompe a metà; un giro uguale all'altro.
## Senza schermo, con una sala finta: vetro, tre luci, ambiente.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var guai := 0
	var livello := Node3D.new()
	add_child(livello)
	var sala := Node3D.new()
	sala.name = "Sala"
	livello.add_child(sala)
	var vetro := MeshInstance3D.new()
	vetro.name = "sala_cupola_vetro"
	vetro.mesh = BoxMesh.new()
	var prima := StandardMaterial3D.new()
	vetro.set_surface_override_material(0, prima)
	sala.add_child(vetro)
	var luci: Array[Light3D] = []
	for n in ["luce_emergenza_01", "luce_neon_01", "luce_lampione"]:
		var l: Light3D = SpotLight3D.new() if n == "luce_lampione" else OmniLight3D.new()
		l.name = n
		l.position = Vector3(2, 3, 4)
		l.light_energy = 2.0
		sala.add_child(l)
		luci.append(l)
	var env := Environment.new()
	env.ambient_light_color = Color(0.1, 0.2, 0.3)
	env.volumetric_fog_density = 0.015
	for giro in 3:
		var tr := Traversata.new()
		livello.add_child(tr)
		tr.prepara(sala, env)
		tr.avvia()
		tr.set_process(false)
		var fino := Traversata.DURATA if giro == 0 else 9.0
		var t := 0.0
		while t < fino:
			tr.vai_a(t)
			if t < 3.4:
				guai += _se(luci.any(func(l: Light3D): return l.light_cull_mask == 0), "una luce si spegne prima che arrivi l'acqua (%.1f)" % t)
			if t > 5.6 and t < 5.85:
				guai += _se(luci[2].light_cull_mask != 0, "il lampione non si spegne quando gli passa l'acqua")
			if t > 7.0 and t < 8.0:
				guai += _se(luci[0].light_cull_mask != 0, "la rossa resta accesa sott'acqua")
				guai += _se(luci[2].light_cull_mask == 0, "il lampione non si è riacceso")
			if t > 15.65 and t < 16.05:
				guai += _se(tr.vicinanza <= 0.5, "nel mezzo secondo di niente la sua luce è già andata via")
			t += 0.05
		if giro == 0:
			tr.finisci()
		elif giro == 2:
			# (il terzo va avanti da solo fino in fondo: il mare finisce, poi le luci tornano una alla volta)
			var finita := [0, 0]
			tr.finita.connect(func(): finita[0] += 1)
			tr.spenta.connect(func(): finita[1] += 1)
			tr.t = 20.9
			tr._process(0.2)
			guai += _se(finita != [1, 0] or not tr.in_corso, "dopo il mare le luci devono ancora tornare %s" % [finita])
			tr._process(10.0)
			guai += _se(finita != [1, 1] or tr.in_corso, "alla fine tutto spento %s" % [finita])
		tr.free()      # al secondo giro se ne va a metà
		guai += _se(vetro.get_surface_override_material(0) != prima, "il vetro non è tornato (giro %d)" % giro)
		for l in luci:
			guai += _se(l.light_cull_mask == 0 or l.light_energy != 2.0, "%s non è tornata (giro %d)" % [l.name, giro])
		guai += _se(not env.ambient_light_color.is_equal_approx(Color(0.1, 0.2, 0.3)) or not is_equal_approx(env.volumetric_fog_density, 0.015), "l'ambiente non è tornato (giro %d)" % giro)
	print("TEST TRAVERSATA: %s" % ("OK" if guai == 0 else "%d ERRORI" % guai))
	get_tree().quit(1 if guai else 0)


func _se(male: bool, che: String) -> int:
	if male:
		printerr("ERRORE ", che)
	return 1 if male else 0
