extends Node
## I tempi del Serpentone, senza sala e senza giocatore: ogni tubo si percorre intero sul binario; la durata, la punta
## e la corda sono quelle della partitura; mai fermi, mai fuori, mai un salto fuori dai sipari.
## Uso: godot --headless --path godot --script res://tests/run.gd -- res://tests/squadre/torre/test_serpentone_tempi.gd

## Durata attesa (s) del tubo nuovo e punta (m/s), dalla simulazione della visione (torre_inseguimento.md).
const ATTESI := {"G1": [21.0, 15.5], "G2": [26.0, 14.0], "G3": [13.5, 14.5], "G4": [23.0, 16.0]}

var _ko := 0


class FintaSala extends Node3D:
	var dati := {}


func ok(c: bool, cosa: String) -> void:
	print("  ok    " if c else "  FALLITO ", cosa)
	if not c:
		_ko += 1


func _ready() -> void:
	var sala := FintaSala.new()
	sala.dati = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ambiente/inseguimento/inseguimento_gioco.json"))
	add_child(sala)
	var serp := Serpentone.new()
	serp.sala = sala
	serp.lei_nei_tubi = false
	sala.add_child(serp)
	for f in serp.passi():
		f.call()
	ok(serp._pezzi != null, "le mesh cotte sono di questa partitura")
	var totale := 0.0
	var metri := 0.0
	for nome in serp.tubi:
		var d: Dictionary = serp.tubi[nome]
		var b := serp._binario_di(d)
		var corda := CordaLei.new()
		b.parti(0.7, float(d["dati"]["v0"]))
		var t0 := -1.0
		var t1 := 0.0
		var punta := 0.0
		var lenta := 99.0
		var th := 0.0
		var salto := 0.0
		var giro := 0.0
		var minimo := 99.0
		var righe := ""
		var tr := -1
		var pos := b.punto(b.s)
		while b.avanza(1.0 / 60.0) and b.tempo < 60.0:
			var q := b.punto(b.s)
			var k := b.pezzo_di(b.s)
			if k == b.pezzo_di(b.s - b.v / 60.0):
				salto = maxf(salto, q.distance_to(pos) - b.v / 60.0)
			pos = q
			if k == 1:
				if t0 < 0.0:
					t0 = b.tempo
				t1 = b.tempo
				punta = maxf(punta, b.v)
				lenta = minf(lenta, b.v)
				th = maxf(th, absf(b.th))
				giro = maxf(giro, absf(b.kap * b.v))
				corda.passo(1.0 / 60.0, b.valore("corda", b.s, 99.0))
				minimo = minf(minimo, corda.distanza)
			var i := b.tratto_di(b.s)
			if i != tr:
				tr = i
				righe += " %s %.1fs/%.0f" % [b.tratti[i]["nome"], b.tempo, b.v]
		var att: Array = ATTESI[d["nome"]]
		totale += t1 - t0
		metri += float(d["fine"]) - float(d["inizio"])
		print("%s: %.1f s, punta %.1f m/s, minimo %.1f, parete %.0f gradi, giro %.0f gradi/s, lei al più vicino %.1f m |%s" % [d["nome"], t1 - t0, punta, lenta, rad_to_deg(th), rad_to_deg(giro), minimo, righe])
		ok(absf((t1 - t0) - float(att[0])) < float(att[0]) * 0.08, "%s dura circa %.1f s" % [d["nome"], att[0]])
		ok(absf(punta - float(att[1])) < 1.3, "%s va fino a circa %.0f m/s" % [d["nome"], att[1]])
		ok(lenta > 2.0 and b.tempo < 60.0, "%s non si ferma mai" % d["nome"])
		ok(salto < 0.03, "%s senza salti (%.3f m)" % [d["nome"], salto])
	print("in tutto %.0f m e %.1f s" % [metri, totale])
	print("RISULTATO: ", "tutto a posto" if _ko == 0 else "%d falliti" % _ko)
	get_tree().quit(1 if _ko > 0 else 0)
