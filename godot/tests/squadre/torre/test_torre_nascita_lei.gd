extends Node
## CI: {"nome": "Torre: lei nasce dietro l'oblò senza leggere dal disco", "fps": 0}
## Costruendo la torre a pezzi, le animazioni di lei sono già in memoria quando nasce (SalaTorre.risorse, nel thread):
## lette sul fotogramma erano 397 ms in CI.


func _ready() -> void:
	var t: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	t.set(&"inseguimento_scena", null)
	t.set(&"costruzione_a_pezzi", true)
	add_child(t)
	var era := {}
	for f in [MedusaAffacciata.ANIMAZIONI_INSEGUIMENTO, MedusaAffacciata.GESTI]:
		era[f] = ResourceLoader.has_cached(f)
	await t.costruisci_a_pezzi(8.0)
	var ko := 0
	for f: String in era:
		var c_e := t._precaricate.any(func(r): return r is Resource and (r as Resource).resource_path == f) or f in SalaTorre.risorse()
		print("  ok    " if c_e else "  FALLITO ", f.get_file(), " è fra le risorse chieste al thread (prima in memoria: %s)" % era[f])
		ko += 0 if c_e else 1
	# a freddo, da qui: la nascita con le risorse tenute
	var tieni: Array = SalaTorre.risorse().map(func(p): return load(p))
	var o := ObloLei.new()
	o.posa = "occhio"
	add_child(o)
	var u := Time.get_ticks_usec()
	o.prepara_lei(0)
	var ms := (Time.get_ticks_usec() - u) / 1000.0
	print("  ok    " if ms < 60.0 else "  FALLITO ", "lei nasce in %.1f ms (al più 60; %d risorse tenute)" % [ms, tieni.size()])
	ko += 0 if ms < 60.0 else 1
	# ogni parte viva del corpo (MedusaStatue.PARTI_VIVE, caricata con load() quando lei nasce) è tenuta in memoria da LeiOblo
	var tenute: Array = LeiOblo.PARTI_VIVE.map(func(m): return m.resource_path) + LeiOblo.MATERIALI.values().map(func(m): return m.resource_path)
	var fuori: Array = MedusaStatue.PARTI_VIVE.values().filter(func(p): return not p in tenute)
	print("  ok    " if fuori.is_empty() else "  FALLITO ", "le parti vive di lei sono tutte in LeiOblo.PARTI_VIVE (mancano: %s)" % [fuori])
	ko += 0 if fuori.is_empty() else 1
	print("RISULTATO: ", "tutto a posto" if ko == 0 else "%d falliti" % ko)
	get_tree().quit(1 if ko > 0 else 0)
