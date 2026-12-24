extends "res://tests/collaudo/scatti_pozze_lei.gd"
## «L'acqua non mente» (jilly-mente, 24 dicembre): la luce di lei ferma sotto una pozza, stessa inquadratura, con la
## pozza che non brilla (prima) e che brilla (dopo), da lontano e dal bordo.
## Uso: come scatti_pozze_lei.gd, con argomenti <cartella> resto


func _seconda_parte(_sud: WaterTank, _resto: bool) -> void:
	var ovest := e.find_child("Pozza_1_4", false, false) as WaterTank
	var o := e.to_local(ovest.global_position)
	for acceso in [false, true]:
		AcquaDiLei.acqua_brilla = acceso
		if acqua.in_giro():
			acqua.lascia()
		await _fisica(4)
		if not acqua.percorri(PackedVector3Array([lei._sotto(ovest), lei._sotto(ovest) + Vector3(0.001, 0, 0)]), 1.0, null, 0.0):
			print("SCATTI la luce non parte")
			continue
		await _fisica(60)
		if not acceso:
			AcquaDiLei.fai_brillare(AcquaDiLei._luce, false)
		var n := "dopo" if acceso else "prima"
		print("SCATTI luce in %s energia %.2f, pozza %s pelo %.2f" % [AcquaDiLei._luce.global_position, AcquaDiLei._luce.light_energy, ovest.global_position, ovest.get_surface_global_y()])
		await _occhi_su(Vector3(3.0, 0, -r), Vector3(o.x, -0.1, o.z))
		await _fisica(12)
		await _scatta("lontano_" + n)
		await _occhi_su(Vector3(o.x, 0, r), Vector3(o.x, -0.3, o.z))
		await _fisica(12)
		await _scatta("bordo_" + n)


func _morte(_sud: WaterTank) -> void:
	pass


## (fra uno scatto e l'altro il motore non disegna: sul renderer software il giro passa da un quarto d'ora a un paio di
## minuti)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	super._ready()


func _scatta(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 10:
		await get_tree().process_frame
	await super._scatta(nome)
	RenderingServer.render_loop_enabled = false
