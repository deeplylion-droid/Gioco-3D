extends "res://tests/scatti_inizio.gd"
## Banco: gli stessi momenti della scena dopo i lampi, con le otto rosse più o meno raccolte attorno alle lampade.

## variante -> per ogni rossa (01-08) [quanto della sua energia, portata, attenuazione]. «p» in fondo: le due che pulsano al massimo del battito.
const PIENA := [1.0, 4.2, 1.8]
const PROVE := {
	"v0": [PIENA, PIENA, PIENA, PIENA, PIENA, PIENA, PIENA, PIENA],
	"v1": [[0.7, 3.6, 2.0], [0.6, 3.2, 2.0], [0.7, 3.0, 2.0], [0.5, 3.0, 2.0], [0.8, 3.6, 1.8], PIENA, [0.6, 3.2, 2.0], [0.5, 3.0, 2.0]],
	"v2": [[0.5, 3.2, 2.0], [0.4, 2.8, 2.0], [0.5, 2.6, 2.0], [0.35, 2.4, 2.0], [0.7, 3.2, 1.8], [0.7, 3.2, 1.8], [0.4, 2.8, 2.0], [0.35, 2.4, 2.0]],
	"v3": [[0.4, 3.0, 2.0], [0.25, 2.4, 2.0], [0.35, 2.2, 2.0], [0.22, 2.0, 2.0], [0.6, 3.0, 1.8], [0.6, 3.0, 1.8], [0.25, 2.4, 2.0], [0.22, 2.0, 2.0]],
}


func _scatta(cartella: String, nome: String, s: Node) -> void:
	for v: String in ["v0", "v1", "v2", "v2p", "v3"]:
		var rosse: Array = s.get(&"luci").get(&"_rosse")
		for i in rosse.size():
			var q: Array = PROVE[v.trim_suffix("p")][i]
			var o := (rosse[i] as Node).get(&"_omni") as OmniLight3D
			var battito := 1.0
			if i in [3, 7]:
				battito = 1.0 if v.ends_with("p") else 0.425
			o.light_energy = 2.8 * float(q[0]) * battito * float((rosse[i] as Node).get(&"fattore"))
			o.omni_range = q[1]
			o.omni_attenuation = q[2]
		await super._scatta(cartella, nome + "_" + v, s)
