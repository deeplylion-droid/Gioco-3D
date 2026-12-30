extends "res://tests/scatti_luce.gd"
## Le stesse viste con la qualità automatica scesa fino in fondo (RisoluzioneDinamica, ultimo gradino): come su un computer in affanno.


func scatta(nome: String, v: Dictionary, st: String, pr := "alto", modo := "nuova", cartella := "/tmp") -> void:
	var rd := Grafica.risoluzione_dinamica
	if rd.gradino == 0:
		rd._vai(rd.gradini.size() - 1)
		print("ultimo gradino: ", rd.gradino, " ", rd.gradini[rd.gradino])
	await super(nome + "_scesa", v, st, pr, modo, cartella)
