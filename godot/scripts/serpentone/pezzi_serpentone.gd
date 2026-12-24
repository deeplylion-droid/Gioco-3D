class_name PezziSerpentone
extends Resource
## Le mesh dei tubi del Serpentone già fatte (tools/serpentone_cuoci.gd): per ogni tubo una lista di pezzi
## [s0, s1, mesh], in ordine. firma: di quale partitura sono (se la forma cambia si rifanno).

@export var firma := ""
@export var mesh := {}

const COLONNE := 40
const LUNGO := 12.0          # m di un pezzo: si disegnano solo quelli vicini
const ANELLI_M := 0.4


## La forma dei tubi in una stringa (metri, giri, pendenze): se cambia, le mesh cotte non valgono più.
static func firma_di(partitura: Dictionary) -> String:
	var t := ""
	for g in partitura["tubi"]:
		t += String(g["nome"])
		for d in g["tratti"]:
			t += "|%s,%s,%s" % [d["metri"], d["giro"], d["pendenza"]]
	return t.md5_text()


## Il tubo lungo [param l] (locale) da [param s0] a [param s1]: UV.x il giro (0 = fondo), UV.y i metri.
## [param imbuto]: quanti metri di raggio in più in fondo (da 30 cm dopo l'inizio, dritto).
static func tubo(l: PackedVector3Array, s0: float, s1: float, r := BinarioTubo.RAGGIO, imbuto := 0.0) -> ArrayMesh:
	var b := BinarioTubo.new()
	b.aggiungi(l)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var tg := PackedFloat32Array()
	var idx := PackedInt32Array()
	var m := int(ceilf((s1 - s0) / ANELLI_M))
	for i in m + 1:
		var s := s0 + (s1 - s0) * i / m
		var c := b.punto(s, 0)
		var f := b.telaio(s, 0)
		var rr := r + imbuto * maxf(s - s0 - 0.3, 0.0) / (s1 - s0 - 0.3)
		for k in COLONNE + 1:
			var a := TAU * k / COLONNE
			var d := f.x * sin(a) - f.y * cos(a)
			v.append(c + d * rr)
			n.append(d)
			uv.append(Vector2(float(k) / COLONNE, s))
			var ta := f.x * cos(a) + f.y * sin(a)
			tg.append_array([ta.x, ta.y, ta.z, 1.0])
	for i in m:
		for k in COLONNE:
			var q := i * (COLONNE + 1) + k
			idx.append_array([q, q + 1, q + COLONNE + 1, q + 1, q + COLONNE + 2, q + COLONNE + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Tutti i pezzi di un tubo, tagliati ai cambi di tratto (ogni tratto ha il suo materiale).
static func pezzi_di(tratti: Array, l: PackedVector3Array) -> Array:
	var out := []
	for d in tratti:
		var s0 := float(d["s0"])
		var s1 := float(d["s1"])
		var n := maxi(1, int(roundf((s1 - s0) / LUNGO)))
		for i in n:
			var a := lerpf(s0, s1, float(i) / n)
			var c := lerpf(s0, s1, float(i + 1) / n)
			out.append([a, c, tubo(l, a, c)])
	return out
