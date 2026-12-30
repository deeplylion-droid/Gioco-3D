extends "res://tests/screenshots_interni.gd"
## Le stesse viste con la qualità automatica scesa fino in fondo (RisoluzioneDinamica, ultimo gradino): come su un computer in affanno.


func _shot(file: String, pos: Vector3, look: Vector3) -> void:
	var rd := Grafica.risoluzione_dinamica
	if rd.gradino == 0:
		rd._vai(rd.gradini.size() - 1)
		print("ultimo gradino: ", rd.gradino, " ", rd.gradini[rd.gradino])
	await super(file + "_scesa", pos, look)
