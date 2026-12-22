extends Node
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	var s := SalaSottomarino.new()
	get_tree().root.add_child(s)
	for i in 5:
		await get_tree().process_frame
	print("TL: lunghezza %.1f m, porta a %s" % [s.lunghezza(), str(s.get(&"PORTA_S"))])
	get_tree().quit()
