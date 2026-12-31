class_name CioccheFoto
## Le ciocche che nella foto ricordo le scendono davanti al collo, dove il collo entra nella parete del tubo
## (l'autore, 31 dicembre: «copri leggermente dove si vede che il suo collo si infila nel tubo, mettici qualcosa davanti»).
## Fatte come le altre sue ciocche (Medusa_Ciocche): un nastro spesso, stretto in punta e all'attacco, UV.y dalla punta alla radice, il
## colore che va dal rosa delle punte al bianco. Il materiale è lo stesso.

const LATI := 8
const ANELLI := 30
const PUNTA := Color(1.0, 0.46, 0.75)
const RADICE := Color(0.97, 0.89, 0.98)
const BORDO := Color(0.62, 0.24, 0.42)
## Larghezza (m) e punti dalla radice alla punta, rispetto al centro del viso (X alla sua sinistra, Z verso l'obiettivo): dietro il bordo del
## viso, poi giù lungo la linea dove il collo tocca la parete. Stanno tutti dentro il tubo.
const CIOCCHE := [
	[0.056, [Vector3(-0.120, -0.172, -0.009), Vector3(-0.056, -0.242, 0.085), Vector3(-0.007, -0.318, 0.149), Vector3(0.042, -0.378, 0.198), Vector3(0.085, -0.425, 0.243), Vector3(0.095, -0.475, 0.268)]],
	[0.050, [Vector3(-0.164, -0.158, -0.034), Vector3(-0.104, -0.246, 0.034), Vector3(-0.056, -0.330, 0.100), Vector3(-0.008, -0.399, 0.162), Vector3(0.021, -0.468, 0.213)]],
	[0.046, [Vector3(-0.073, -0.197, 0.020), Vector3(-0.024, -0.274, 0.063), Vector3(0.022, -0.345, 0.115), Vector3(0.074, -0.404, 0.174), Vector3(0.108, -0.443, 0.217), Vector3(0.127, -0.470, 0.246)]],
	[0.040, [Vector3(-0.023, -0.204, 0.063), Vector3(0.018, -0.265, 0.123), Vector3(0.058, -0.318, 0.180), Vector3(0.096, -0.365, 0.226), Vector3(0.116, -0.409, 0.249)]],
	[0.024, [Vector3(-0.144, -0.181, 0.004), Vector3(-0.088, -0.289, 0.088), Vector3(-0.059, -0.363, 0.151), Vector3(-0.027, -0.427, 0.211), Vector3(-0.027, -0.486, 0.249)]],
	[0.028, [Vector3(0.005, -0.223, 0.038), Vector3(0.042, -0.302, 0.092), Vector3(0.077, -0.365, 0.142), Vector3(0.103, -0.410, 0.186)]],
	[0.034, [Vector3(-0.088, -0.177, 0.035), Vector3(-0.042, -0.243, 0.127), Vector3(-0.014, -0.320, 0.191), Vector3(0.028, -0.384, 0.241), Vector3(0.056, -0.455, 0.282)]],
	[0.030, [Vector3(-0.154, -0.177, -0.049), Vector3(-0.089, -0.281, 0.013), Vector3(-0.043, -0.363, 0.078), Vector3(0.013, -0.422, 0.147), Vector3(0.054, -0.465, 0.202)]],
	[0.038, [Vector3(0.005, -0.206, 0.075), Vector3(0.053, -0.271, 0.146), Vector3(0.095, -0.332, 0.195), Vector3(0.132, -0.382, 0.241), Vector3(0.151, -0.432, 0.277), Vector3(0.149, -0.480, 0.301)]],
	[0.028, [Vector3(0.027, -0.229, 0.040), Vector3(0.076, -0.305, 0.104), Vector3(0.117, -0.363, 0.163), Vector3(0.149, -0.406, 0.217), Vector3(0.163, -0.452, 0.251)]],
]


## Quanto è larga una ciocca lungo di sé (0 punta, 1 radice), come quelle vere.
static func _larga(v: float) -> float:
	return 0.12 + 0.88 * smoothstep(0.0, 0.55, v) * (1.0 - 0.85 * smoothstep(0.80, 1.0, v))


static func mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for i in CIOCCHE.size():
		var larga: float = CIOCCHE[i][0]
		var c := Curve3D.new()
		c.bake_interval = 0.01
		var pp: Array = CIOCCHE[i][1]
		for k in pp.size():
			var prima: Vector3 = pp[maxi(k - 1, 0)]
			var dopo: Vector3 = pp[mini(k + 1, pp.size() - 1)]
			c.add_point(pp[k], (prima - dopo) / 6.0, (dopo - prima) / 6.0)
		var lunga := c.get_baked_length()
		for a in ANELLI + 1:
			var v := 1.0 - float(a) / ANELLI          # (si parte dalla radice)
			var s := lunga * (1.0 - v)
			var p := c.sample_baked(s, true)
			var t := (c.sample_baked(minf(s + 0.012, lunga), true) - c.sample_baked(maxf(s - 0.012, 0.0), true)).normalized()
			# il piatto verso l'obiettivo, che gira un poco lungo la ciocca, e un'onda
			var x := t.cross(Vector3.BACK).normalized().rotated(t, 0.75 * sin(s * 12.0 + i * 1.9) + 0.30 * sin(s * 31.0 + i * 2.7))
			var z := x.cross(t).normalized()
			p += (x * 0.006 * sin(s * 24.0 + i * 2.3) + z * 0.004 * sin(s * 37.0 + i)) * smoothstep(0.0, 0.05, s)
			var w := larga * 0.5 * _larga(v) * (1.0 + 0.10 * sin(s * 42.0 + i * 1.3))
			var g := w * 0.32
			var colore := PUNTA.lerp(RADICE, smoothstep(-0.52, -0.24, p.y))
			for k in LATI + 1:
				var an := TAU * k / LATI
				# (i bordi più rosa e più scuri, come dove le altre si toccano: se no col flash in faccia fanno una macchia sola)
				st.set_color(colore.lerp(BORDO, 0.62 * pow(absf(cos(an)), 2.0)))
				st.set_uv(Vector2(float(k) / LATI, v))
				st.set_normal((x * cos(an) * g + z * sin(an) * w).normalized())
				st.add_vertex(p + x * cos(an) * w + z * sin(an) * g)
		for a in ANELLI:
			for k in LATI:
				var q := base + a * (LATI + 1) + k
				for j: int in [q, q + LATI + 1, q + 1, q + 1, q + LATI + 1, q + LATI + 2]:
					st.add_index(j)
		base += (ANELLI + 1) * (LATI + 1)
	st.generate_tangents()
	return st.commit()


static func crea() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Ciocche"
	mi.mesh = mesh()
	mi.material_override = LeiOblo.MATERIALI["M_ciocche"]
	return mi
