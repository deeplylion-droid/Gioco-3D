extends Node
## Misura dove vanno le staffe degli scarichi nella torre finita e le scrive in torre_scarichi.json ("staffe"). Da rilanciare se
## cambiano le strade o la torre. Uso: ... --script res://tests/run.gd -- res://tests/torre/cuoci_staffe.gd


func _ready() -> void:
	var t: SalaTorre = load("res://scenes/sala/torre/sala_torre.tscn").instantiate()
	t.oblo_lei = false
	t.set(&"inseguimento_scena", null)
	add_child(t)
	for i in 4:
		await get_tree().physics_frame
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ScarichiTorre.STRADE))
	var tutte: Array = []
	for v in t.scarichi_torre.vasche:
		tutte.append(t.scarichi_torre.trova_staffe(v["linea"], v["metri"]))
	d["staffe"] = tutte
	var f := FileAccess.open(ScarichiTorre.STRADE, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	print("STAFFE ", tutte.map(func(x): return x.size()))
	get_tree().quit()
