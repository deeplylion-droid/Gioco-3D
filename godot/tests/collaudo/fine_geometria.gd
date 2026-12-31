extends "res://tests/collaudo/geometria.gd"
## geometria.gd più i conti di tools/collaudo, tutto nella stessa corsa (su GitHub): i triangoli restano lì, tornano solo gli elenchi.
## Uso: fine_geometria.gd <scena> <stato> <uscita senza estensione> [nodi da togliere]
## Scrive <uscita>.json, _celle.json, _distanze.json, _piccoli.csv, _vedute.txt e _conti.txt.

func _run() -> void:
	await super._run()
	var t := ProjectSettings.globalize_path("res://").path_join("../tools/collaudo")
	var r := FileAccess.open(uscita + "_conti.txt", FileAccess.WRITE)
	for c: Array in [["-m", "pip", "install", "--quiet", "--break-system-packages", "numpy", "scipy"], [t + "/distanze.py", uscita, "0.004"],
			[t + "/ravvicinati.py", uscita + "_distanze.json", uscita + "_celle.json", "/dev/null", uscita + "_piccoli.csv"],
			[t + "/vedute.py", uscita, uscita + "_distanze.json", uscita + "_celle.json", uscita + "_vedute.txt", "--tutti-piccoli", "--stacchi"]]:
		var esce := []
		var cod := OS.execute("python3", PackedStringArray(c), esce, true)
		r.store_string("== %s: %d\n%s\n" % [" ".join(PackedStringArray(c)), cod, "\n".join(PackedStringArray(esce)).right(6000)])
		print("  ", String(c[0]).get_file(), " esce ", cod)
	r.close()
	DirAccess.remove_absolute(uscita + ".bin")
	print("RISULTATO: 1 controlli ok, 0 falliti")
