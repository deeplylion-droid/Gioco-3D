extends Node
## Fa i campioni del riscaldamento (res://riscaldamento/<squadra>/) di shader, materiali e scene: un materiale senza
## texture per ogni shader che usano. Quando test_mai_uno_scatto è rosso, basta lanciare questo con quello che nomina.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/aggiorna_campioni.gd <squadra> res://... [res://...]

const Risalita := preload("res://tests/aggiorna_risorse_risalita.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args().slice(1)
	if a.size() < 2:
		printerr("uso: aggiorna_campioni.gd <squadra> res://... [res://...]")
		get_tree().quit(2)
		return
	var cartella := RiscaldamentoShader.CAMPIONI + a[0] + "/"
	DirAccess.make_dir_recursive_absolute(cartella)
	for p in a.slice(1):
		var r := load(p)
		var materiali: Array = []
		if r is Shader:
			var m := ShaderMaterial.new()
			m.shader = r
			materiali.append(m)
		elif r is Material:
			materiali.append(r)
		elif r is PackedScene:
			var n := (r as PackedScene).instantiate()
			materiali = MaterialiUsati.di(n).values()
			n.free()
		for i in materiali.size():
			var file := cartella + p.get_file().get_basename() + ("_%d" % i if materiali.size() > 1 else "") + ".tres"
			print("%s: %s" % [file, error_string(ResourceSaver.save(Risalita.campione(materiali[i]), file))])
	get_tree().quit()
