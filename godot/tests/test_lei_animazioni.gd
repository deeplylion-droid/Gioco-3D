extends Node
## Test delle animazioni di lei per l'inseguimento (tools/blender/medusa_inseguimento.py, libreria
## assets/models/medusa/medusa_inseguimento.res), sul modello vero dentro una MedusaAffacciata:
## 1. la libreria c'è, con le 8 animazioni, le durate e i cicli giusti;
## 2. la salita parte 5 m sotto e finisce nella posa iniziale di incombe; respinta e scende finiscono 5 m
##    sotto; incombe e colpo_grata girano in tondo senza scatti;
## 3. la presa chiude le mani davanti, dove c'è chi è nella vasca, e apre la fauce;
## 4. colpo_grata batte i palmi sul piano della grata senza attraversarlo;
## 5. in SB1 le mani restano sul bordo del pozzo e l'occhio sopra;
## 6. le zampe incrociate sul petto restano sul petto in tutte (regola del GDD: il seno resta coperto).
## Uso: godot --headless --path godot --fixed-fps 60 --script res://tests/run.gd -- res://tests/test_lei_animazioni.gd

const DURATE := {
	&"sale_dall_acqua": 1.6, &"sale_dall_acqua_veloce": 1.0, &"sale_puntata": 1.6, &"sale_mano": 1.6, &"incombe": 2.4, &"presa": 1.2,
	&"respinta": 1.2, &"scende": 1.0, &"colpo_grata": 0.5, &"colpo_grata_sbieco": 0.5, &"affacciata_sb1": 5.4,
	&"carica": 2.0, &"scatto": 0.8,
	&"pozza_esce": 2.2, &"pozza_attesa": 2.4, &"pozza_presa": 0.8, &"pozza_respinta": 1.0, &"pozza_scende": 1.2,
}
const IN_CICLO := [&"incombe", &"colpo_grata", &"colpo_grata_sbieco", &"pozza_attesa"]
## Gli stessi valori di tools/blender/medusa_inseguimento.py (lei guarda verso +Z).
const GRAB := Vector3(0.0, 3.85, 2.4)
const GRATA := 2.3
const BORDO_SB1 := Vector2(1.0, 0.8)    # davanti, in alto

var lei: MedusaAffacciata
var ap: AnimationPlayer
var sk: Skeleton3D
var _passed := 0
var _failed := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	if cond:
		_passed += 1
		print("  ok    ", what)
	else:
		_failed += 1
		printerr("  FALLITO ", what)


func _run() -> void:
	lei = MedusaAffacciata.new()
	lei.model = load("res://assets/models/medusa/medusa.glb")
	lei.animazioni_inseguimento = true
	lei.animazione = &"inseguimento/incombe"
	add_child(lei)
	await get_tree().process_frame
	ap = lei.get_model_instance().find_child("AnimationPlayer", true, false) as AnimationPlayer
	sk = lei.get_model_instance().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D

	print("La libreria")
	check(ap.has_animation_library(&"inseguimento"), "le animazioni dell'inseguimento sono nell'AnimationPlayer di lei")
	for nome: StringName in DURATE:
		var a := ap.get_animation(StringName("inseguimento/" + nome))
		check(a != null and absf(a.length - float(DURATE[nome])) < 0.01
				and (a.loop_mode == Animation.LOOP_LINEAR) == IN_CICLO.has(nome),
			"%s: %.1f s%s" % [nome, float(DURATE[nome]), ", in ciclo" if IN_CICLO.has(nome) else ""])

	print("Su e giù, raccordi e cicli")
	var su := _ossa(&"incombe", 0.0)
	var fine_sale := _ossa(&"sale_dall_acqua", 1.6)
	var fine_veloce := _ossa(&"sale_dall_acqua_veloce", 1.0)
	var sc1 := _scarto(fine_sale, su)
	var p1 := peggiore
	check(sc1 < 0.03 and _scarto(fine_veloce, su) < 0.03,
		"la salita finisce nella posa iniziale di incombe (scarto %.3f m, %s)" % [maxf(sc1, _scarto(fine_veloce, su)), p1])
	check(_ossa(&"sale_dall_acqua", 0.0)["radice"].y < su["radice"].y - 4.5, "e parte 5 m più sotto, sott'acqua")
	# la salita veloce con l'occhio puntato (0.3.21): stessa posa finale, parte 5 m sotto e passa 2,9 m sotto allo stesso
	# momento di sale_dall_acqua (da lì parte dove c'è poco spazio sotto: i tempi del gioco non cambiano)
	for nuova in [&"sale_puntata", &"sale_mano"]:
		var sc_p := _scarto(_ossa(nuova, 1.6), su)
		check(sc_p < 0.03 and _ossa(nuova, 0.0)["radice"].y < su["radice"].y - 4.5,
			"%s finisce nella posa iniziale di incombe (scarto %.3f m, %s) e parte 5 m sotto" % [nuova, sc_p, peggiore])
		var t29 := [-1.0, -1.0]
		for k in 2:
			for i in 97:
				if t29[k] < 0.0 and _ossa([&"sale_dall_acqua", nuova][k], i / 60.0)["radice"].y >= _ossa([&"sale_dall_acqua", nuova][k], 1.6)["radice"].y - 2.9:
					t29[k] = i / 60.0
		check(absf(t29[0] - t29[1]) < 0.04, "%s passa 2,9 m sotto quando sale_dall_acqua (%.2f e %.2f s)" % [nuova, t29[0], t29[1]])
	check(_ossa(&"respinta", 1.2)["radice"].y < su["radice"].y - 4.5 and _ossa(&"scende", 1.0)["radice"].y < su["radice"].y - 4.5,
		"respinta e scende finiscono 5 m sotto")
	for nome in [&"presa", &"respinta", &"scende"]:
		var sc := _scarto(_ossa(nome, 0.0), su)
		check(sc < 0.03, "%s parte dalla posa di incombe (scarto %.3f m, %s)" % [nome, sc, peggiore])
	check(_scarto(_ossa(&"incombe", 2.4 - 0.001), su) < 0.02 and _scarto(_ossa(&"colpo_grata", 0.5 - 0.001), _ossa(&"colpo_grata", 0.0)) < 0.02
			and _scarto(_ossa(&"colpo_grata_sbieco", 0.5 - 0.001), _ossa(&"colpo_grata_sbieco", 0.0)) < 0.02,
		"incombe e colpo_grata (anche di sbieco) finiscono come cominciano (ciclo senza scatti)")
	check(su["occhio"].y > 3.38 + 0.8, "da su l'occhio è ben sopra l'acqua della vasca (%.2f m)" % su["occhio"].y)
	var salto := 0.0
	var dove := ""
	for nome: StringName in DURATE:
		if nome == &"colpo_grata" or nome == &"colpo_grata_sbieco":
			continue    # lo schiaffo è veloce di proposito: sotto
		var v := _salto_massimo(nome)
		if v > salto:
			salto = v
			dove = "%s, %s" % [nome, peggiore]
	check(salto < 0.35, "nessun osso salta di colpo tra un fotogramma e l'altro (al massimo %.2f m: %s)" % [salto, dove])
	var schiaffo := maxf(_salto_massimo(&"colpo_grata"), _salto_massimo(&"colpo_grata_sbieco"))
	check(schiaffo < 0.5, "lo schiaffo alla grata è secco ma senza scatti (al massimo %.2f m in un fotogramma: %s)" % [schiaffo, peggiore])

	print("La presa")
	var presa := _ossa(&"presa", 0.6)
	var dl: float = presa["mano.L"].distance_to(GRAB)
	var dr: float = presa["mano.R"].distance_to(GRAB)
	check(dl < 0.45 and dr < 0.45, "le mani si chiudono davanti a lei, intorno a chi è nella vasca (%.2f e %.2f m)" % [dl, dr])
	var fauce := false
	var a := ap.get_animation(&"inseguimento/presa")
	for i in a.get_track_count():
		fauce = fauce or a.track_get_type(i) == Animation.TYPE_BLEND_SHAPE
	check(fauce, "e la fauce si apre (blend shape di fauce_apre)")

	print("La grata")
	var oltre := -99.0
	var contatto := -99.0
	for k in 16:
		var o := _ossa(&"colpo_grata", 0.5 * k / 16.0, true)
		for n in o:
			oltre = maxf(oltre, (o[n] as Vector3).z)
		contatto = maxf(contatto, minf((o["mano.L"] as Vector3).z, (o["mano.R"] as Vector3).z))
	check(contatto > GRATA - 0.35, "i palmi arrivano alla grata (polsi a %.2f m, grata a %.1f m)" % [contatto, GRATA])
	check(oltre < GRATA + 0.03, "e niente la attraversa (al massimo a %.2f m)" % oltre)

	print("SB1")
	var peggio := 0.0
	var occhio_basso := 99.0
	for t in [1.4, 2.0, 3.0, 4.5, 5.4]:
		var o := _ossa(&"affacciata_sb1", t)
		for s in [1, -1]:
			var mano: Vector3 = o["mano.L" if s > 0 else "mano.R"]
			peggio = maxf(peggio, mano.distance_to(Vector3(s * 0.58, BORDO_SB1.y + 0.04, BORDO_SB1.x + 0.12)))
		occhio_basso = minf(occhio_basso, (o["occhio"] as Vector3).y)
	check(peggio < 0.12, "le mani restano sul bordo del pozzo (al massimo a %.2f m)" % peggio)
	check(occhio_basso > BORDO_SB1.y + 0.3, "e l'occhio sta sopra il bordo (%.2f m)" % occhio_basso)

	print("La carica e lo scatto del tunnel (0.4.0)")
	var corsa := _ossa(&"insegue_aperta", 0.0)
	var sc_c := _scarto(_ossa(&"carica", 0.0), corsa)
	check(sc_c < 0.03, "la carica parte dalla posa della corsa al tempo 0 (scarto %.3f m, %s)" % [sc_c, peggiore])
	var sc_s := _scarto(_ossa(&"scatto", 0.0), _ossa(&"carica", 2.0))
	check(sc_s < 0.03, "lo scatto parte dalla fine della carica (scarto %.3f m, %s)" % [sc_s, peggiore])
	var sc_f := _scarto(_ossa(&"scatto", 0.8), corsa)
	check(sc_f < 0.03, "e finisce nella posa della corsa al tempo 0 (scarto %.3f m, %s)" % [sc_f, peggiore])
	var indietro: float = (_ossa(&"carica", 1.2)["radice"] as Vector3).z - (corsa["radice"] as Vector3).z
	check(indietro < -0.4, "nella carica si tira indietro (%.2f m)" % indietro)
	var avanti: float = (_ossa(&"scatto", 0.2)["testa"] as Vector3).z - (_ossa(&"carica", 2.0)["testa"] as Vector3).z
	check(avanti > 0.5, "nello scatto la testa va avanti (%.2f m)" % avanti)
	for nome: StringName in [&"carica", &"scatto"]:
		var salto_cs := _salto_massimo(nome)
		check(salto_cs < 0.36, "%s senza scatti fra un fotogramma e l'altro (al più %.2f m, %s)" % [nome, salto_cs, peggiore])

	print("Le pozze (modo MANO, 0.4.0)")
	# spazio di lei = il marker della pozza: origine dove sbatte la mano, +Z verso la passerella
	var attesa := _ossa(&"pozza_attesa", 0.0, true)
	var sc_e := _scarto(_ossa(&"pozza_esce", 2.2, true), attesa)
	check(sc_e < 0.03, "pozza_esce finisce nella posa d'attesa (scarto %.3f m, %s)" % [sc_e, peggiore])
	var sc_l := _scarto(_ossa(&"pozza_attesa", 2.4 - 0.0001, true), attesa)
	check(sc_l < 0.03, "pozza_attesa finisce come comincia (scarto %.3f m, %s)" % [sc_l, peggiore])
	for nome: StringName in [&"pozza_presa", &"pozza_respinta", &"pozza_scende"]:
		var sc_p := _scarto(_ossa(nome, 0.0, true), attesa)
		check(sc_p < 0.03, "%s parte dalla posa d'attesa (scarto %.3f m, %s)" % [nome, sc_p, peggiore])
	var mano: Vector3 = attesa["mano.R"]
	check(mano.distance_to(Vector3(0.0, 0.09, -0.04)) < 0.03, "nell'attesa il polso è sul grigliato, a filo del bordo (%s)" % mano)
	var presa_p: Vector3 = _ossa(&"pozza_presa", 0.35)["mano.R"]
	check(presa_p.distance_to(Vector3(0.0, 0.26, 0.40)) < 0.06, "nella presa il polso è alla caviglia (%s)" % presa_p)
	var punte := []
	for t in ["03", "05", "02", "04"]:
		var p: Vector3 = attesa["tentacolo_%s_10" % t] if attesa.has("tentacolo_%s_10" % t) else Vector3.ZERO
		punte.append(p)
	var sul_grigliato := true
	for p: Vector3 in punte:
		sul_grigliato = sul_grigliato and p.z > 0.2 and p.z < 1.2 and p.y > 0.0 and p.y < 0.1 and absf(p.x) > 0.5
	check(sul_grigliato, "le punte dei quattro tentacoli strisciano sulla passerella (%s)" % [punte])
	var sotto := -99.0
	for nome_t in [[&"pozza_esce", 0.0], [&"pozza_scende", 1.2], [&"pozza_respinta", 1.0]]:
		var o := _ossa(nome_t[0], nome_t[1], true)
		for n in o:
			if (o[n] as Vector3).y > sotto:
				sotto = (o[n] as Vector3).y
				peggiore = "%s, %s" % [nome_t[0], n]
	check(sotto < -0.75, "all'inizio di pozza_esce e alla fine di scende e respinta è tutta sotto il fondo (al più a %.2f m: %s)" % [sotto, peggiore])

	print("Le zampe sul petto")
	# come stanno nella posa di partenza di incombe (il giro dell'asciugamano, 0.8.0), rispetto al petto
	_ossa(&"incombe", 0.0)
	_rif_zampe = _zampe_nel_petto()
	var lontano := 0.0
	var dove_z := ""
	for nome: StringName in DURATE:
		for k in 9:
			_ossa(nome, float(DURATE[nome]) * k / 8.0)
			var v := _zampe_dal_petto()
			if v > lontano:
				lontano = v
				dove_z = "%s a %.2f s" % [nome, float(DURATE[nome]) * k / 8.0]
	# (quelle appoggiate alla pancia cedono quando la schiena si inarca: il petto lo copre il corpetto, test_corpo_lei)
	check(lontano < 0.10, "le due zampe incrociate restano sul petto come in incombe, in tutte le animazioni (al massimo %.2f m di scarto: %s)" % [lontano, dove_z])

	print("RISULTATO: %d controlli ok, %d falliti" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


## Posizioni (spazio di lei) delle ossa all'istante t dell'animazione.
func _ossa(nome: StringName, t: float, tutte := false) -> Dictionary:
	ap.play(StringName("inseguimento/" + nome))
	ap.seek(t, true)
	ap.advance(0.0)
	var out := {}
	var tr := lei.global_transform.affine_inverse() * sk.global_transform
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if tutte or not n.begins_with("tentacolo") or n.begins_with("tentacolo_01_") or n.begins_with("tentacolo_06_"):
			out[n] = tr * sk.get_bone_global_pose(i).origin
	return out


var peggiore := ""   # l'osso che sbaglia di più nell'ultimo controllo (per i messaggi)


func _scarto(a: Dictionary, b: Dictionary) -> float:
	var m := 0.0
	for n in a:
		if b.has(n) and (a[n] as Vector3).distance_to(b[n]) > m:
			m = (a[n] as Vector3).distance_to(b[n])
			peggiore = n
	return m


func _salto_massimo(nome: StringName) -> float:
	var a := ap.get_animation(StringName("inseguimento/" + nome))
	var m := 0.0
	var prima := _ossa(nome, 0.0)
	var n := int(round(a.length * 30.0))
	for k in range(1, n + 1):
		var ora := _ossa(nome, minf(k / 30.0, a.length - 0.0001))
		for b in ora:
			if b != "radice":   # la radice sale e scende in fretta di proposito
				var v: float = (ora[b] as Vector3).distance_to(prima[b]) - (ora["radice"] as Vector3).distance_to(prima["radice"])
				if v > m:
					m = v
					peggiore = "%s a %.2f s" % [b, k / 30.0]
		prima = ora
	return m


## Le ossa delle zampe che passano sul busto e sulla spalla: ognuna nel riferimento dell'osso del busto su
## cui è appoggiata (il più vicino nella posa insegue), come in tools/blender/medusa_inseguimento.py.
const OSSA_ZAMPE := ["tentacolo_01_02", "tentacolo_01_03", "tentacolo_01_04", "tentacolo_01_05",
	"tentacolo_06_02", "tentacolo_06_03", "tentacolo_06_04", "tentacolo_06_05"]
const BUSTO := ["colonna_1", "colonna_2", "petto", "campana"]
var _rif_zampe := {}
var _appoggio := {}


func _zampe_nel_petto() -> Dictionary:
	if _appoggio.is_empty():
		for n in OSSA_ZAMPE:
			# (il centro dell'osso, come nel generatore)
			var io := sk.find_bone(n)
			var p := (sk.get_bone_global_pose(io).origin + sk.get_bone_global_pose(sk.get_bone_children(io)[0]).origin) * 0.5
			var meglio := ""
			var dmin := 99.0
			for b in BUSTO:
				var i := sk.find_bone(b)
				var h := sk.get_bone_global_pose(i).origin
				var figli := sk.get_bone_children(i)
				var c := sk.get_bone_global_pose(figli[0]).origin if figli.size() > 0 else h
				var d := Geometry3D.get_closest_point_to_segment(p, h, c).distance_to(p)
				if d < dmin:
					dmin = d
					meglio = b
			_appoggio[n] = meglio
	var out := {}
	for n in OSSA_ZAMPE:
		var rif := sk.get_bone_global_pose(sk.find_bone(_appoggio[n])).affine_inverse()
		out[n] = rif * sk.get_bone_global_pose(sk.find_bone(n)).origin
	return out


## Quanto si spostano le zampe sul petto rispetto alla posa insegue (dopo _ossa()).
func _zampe_dal_petto() -> float:
	var ora := _zampe_nel_petto()
	var m := 0.0
	for n in ora:
		if _appoggio[n] != "petto":
			continue
		var d := (ora[n] as Vector3).distance_to(_rif_zampe[n])
		if d > m:
			m = d
			peggiore = "%s su %s" % [n, _appoggio[n]]
	return m
