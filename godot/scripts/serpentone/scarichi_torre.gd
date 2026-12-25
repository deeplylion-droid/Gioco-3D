class_name ScarichiTorre
extends Node3D
## La torre con gli scarichi (torre_inseguimento.md, intervento 9). Da ogni vasca di raccolta uno scarico grosso come una botte
## scende lungo muri e tralicci fino al pozzo, con dei manicotti di vetro. Dentro sale un battito rosa: lei va alla vasca
## sotto il tuo prossimo salto, ci resta [member resta] secondi, e torna giù. Aspetti, riparte, salti.
## Se cadi in una vasca hai [member avviso] secondi: la luce sotto i piedi, il canto che muore, il silenzio, una mano
## (AcquaDiLei, modo MANO). Chi sale la scaletta è salvo. Chi non cade non rischia niente: il battito è un avviso, non un muro.
## Le strade le trova tools/torre_scarichi_rotta.py nel vuoto vero. Figlia di SalaTorre ([member SalaTorre.scarichi]).

enum Stato { POZZO, SALE, STA, SCENDE }

const STRADE := "res://assets/ambiente/torre/torre_scarichi.json"
const LATI := 18
const GOMITO := 0.55
## Un manicotto di vetro ogni tanti metri, lungo tanti.
const VETRO_OGNI := 2.6
const VETRO_LUNGO := 0.95
const ROSA := Color(1.0, 0.24, 0.55)
## Lei che aspetta sotto il salto: la luce sui bordi della vasca, e quanto si accende l'acqua (water_murky.gdshader, lei_punto).
const LUCE_VASCA := 4.0
const ACQUA_ACCESA := 0.62

@export var velocita := 5.0
@export var resta := 4.0
@export var pausa := 3.0
@export var avviso := 4.0
@export var silenzio := 1.0
## La mano prende solo chi è sotto la pedana di più di tanto (chi è sulla scaletta alta è salvo).
@export var salvo_sotto := 0.9
@export var letale := true

var torre: Node3D
## Lei è occupata altrove (la conta): il battito torna al pozzo e nessuna vasca chiama.
var fermo := false
var stato := Stato.POZZO
## A quale vasca sta andando (o è).
var vasca := -1
## Metri dal pozzo lungo il suo scarico.
var s := 0.0
## Per ogni vasca: {linea (dal pozzo alla vasca), lungo, acqua: AcquaDiLei, uscita, rett, fondo, pedana, materiale, luce}
var vasche: Array[Dictionary] = []
## La mano che bussa sul bordo della vasca che hai appena saltato: per quali vasche l'ha già fatto, e quante volte in tutto.
const BUSSA_VOLTE := 2
const ASPETTA_VISTA := 5.0
const INCLINATA := -0.42
var bussate: Array[int] = []
var _t := 0.0
var _battito := 0.0
var _colpo := 0.0
var _r := 0.27
var _ferro: StandardMaterial3D
var _aste: Array[Transform3D] = []
var _anelli: Array[Transform3D] = []


func passi() -> Array:
	var out: Array = [func(): name = "Scarichi"]
	for k in 5:
		out.append(func(): _scarico(k))
		out.append(func(): _acqua(k))
	out.append(_ferramenta)
	return out


func _strade() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(STRADE))


## La strada coi gomiti tondi, un punto ogni 12 cm, dal pozzo alla vasca.
static func arrotonda(p: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([p[0]])
	for i in range(1, p.size() - 1):
		var a := p[i - 1] - p[i]
		var c := p[i + 1] - p[i]
		var r := minf(GOMITO, minf(a.length(), c.length()) * 0.49)
		var da := p[i] + a.normalized() * r
		var fino := p[i] + c.normalized() * r
		for k in 9:
			var u := k / 8.0
			out.append(da.lerp(p[i], u).lerp(p[i].lerp(fino, u), u))
	out.append(p[p.size() - 1])
	var fitta := PackedVector3Array([out[0]])
	for i in out.size() - 1:
		var d := out[i].distance_to(out[i + 1])
		var n := maxi(1, int(ceilf(d / 0.12)))
		if d > 0.002:
			for k in n:
				fitta.append(out[i].lerp(out[i + 1], (k + 1.0) / n))
	return fitta


func _scarico(k: int) -> void:
	var d := _strade()
	_r = float(d["raggio"])
	var pp := PackedVector3Array()
	for q: Array in d["strade"][k]:
		pp.append(Vector3(q[0], q[1], q[2]))
	pp.reverse()
	var l := arrotonda(pp)
	var metri := PackedFloat32Array([0.0])
	for i in l.size() - 1:
		metri.append(metri[i] + l[i].distance_to(l[i + 1]))
	var lungo := metri[metri.size() - 1]
	var v := {"linea": l, "metri": metri, "lungo": lungo}
	vasche.append(v)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/serpentone/scarico.gdshader")
	mat.set_shader_parameter(&"rumore", load("res://assets/ambiente/serpentone/rumore.jpg"))
	v["materiale"] = mat
	# il tubo: il telaio si porta avanti senza giri (trasporto parallelo)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var su := Vector3.UP if absf((l[1] - l[0]).normalized().y) < 0.9 else Vector3.RIGHT
	var anello := 0
	var era := false
	for i in l.size():
		var t := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		su = (su - t * su.dot(t)).normalized()
		var lat := t.cross(su)
		var vetro := _vetro_a(metri[i], lungo, l, i)
		if vetro != era or i == 0 or i == l.size() - 1:
			# una flangia dove comincia o finisce il vetro, e ai capi
			_anelli.append(Transform3D(Basis(Quaternion(Vector3.UP, t)), l[i]))
			if i > 0:
				anello += _giro(st, l[i], su, lat, metri[i], era)
		anello += _giro(st, l[i], su, lat, metri[i], vetro)
		era = vetro
	for a in anello - 1:
		for j in LATI:
			var q := a * (LATI + 1) + j
			for w: int in [q, q + LATI + 1, q + 1, q + 1, q + LATI + 1, q + LATI + 2]:
				st.add_index(w)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Scarico%d" % k
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	var punti: Array = d.get("staffe", [])
	for h: Array in punti[k] if k < punti.size() else []:
		_staffa(l, int(h[0]), Vector3(h[1], h[2], h[3]))


func _giro(st: SurfaceTool, c: Vector3, su: Vector3, lat: Vector3, m: float, vetro: bool) -> int:
	var r := _r * (0.93 if vetro else 1.0)
	for j in LATI + 1:
		var a := TAU * j / LATI
		var n := su * cos(a) + lat * sin(a)
		st.set_color(Color(1, 0, 0) if vetro else Color(0, 0, 0))
		st.set_uv(Vector2(float(j) / LATI, m))
		st.set_normal(n)
		st.add_vertex(c + n * r)
	return 1


## Il vetro solo sui tratti dritti, lontano dai capi.
func _vetro_a(m: float, lungo: float, l: PackedVector3Array, i: int) -> bool:
	if m < 0.5 or m > lungo - 0.35 or fposmod(m, VETRO_OGNI) > VETRO_LUNGO:
		return false
	var a := l[maxi(i - 5, 0)]
	var c := l[mini(i + 5, l.size() - 1)]
	return (l[i] - a).normalized().dot((c - l[i]).normalized()) > 0.9995


## Una staffa al punto [param i] dello scarico, fino a [param q] sulla struttura (spazio della torre).
func _staffa(l: PackedVector3Array, i: int, q: Vector3) -> void:
	var t := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
	var d := (q - l[i]).normalized()
	_aste.append(_asta(l[i] + d * _r * 0.9, q + d * 0.012))
	_anelli.append(Transform3D(Basis(Quaternion(Vector3.UP, t)), l[i]))


## Dove vanno le staffe dello scarico [param l]: [punto, x, y, z] della struttura più vicina, una ogni 2,5 m. La chiama solo
## tests/torre/cuoci_staffe.gd, a torre finita: mentre la torre si costruisce a pezzi (dal portone) le collisioni non ci sono ancora
## tutte e i raggi trovavano altri muri, o nessuno. Nel gioco si leggono da torre_scarichi.json.
func trova_staffe(l: PackedVector3Array, metri: PackedFloat32Array) -> Array:
	var out: Array = []
	var sp := get_world_3d().direct_space_state
	var m := 1.3
	for i in l.size():
		if metri[i] < m:
			continue
		var t := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
		var lat := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		var su := lat.cross(t)
		var qui := torre.global_transform * l[i]
		var meglio := 1.6
		var fine := Vector3.INF
		for k in 16:
			var a := TAU * k / 16.0
			var dir := torre.global_basis * (lat * cos(a) + su * sin(a))
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(qui + dir * _r, qui + dir * 1.6, Layers.WORLD))
			if not h.is_empty() and qui.distance_to(h.position) < meglio:
				meglio = qui.distance_to(h.position)
				fine = h.position
		if fine != Vector3.INF:
			var q := torre.global_transform.affine_inverse() * fine
			out.append([i, snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001)])
			m = metri[i] + 2.5
		else:
			m = metri[i] + 0.35
	return out


static func _asta(a: Vector3, c: Vector3) -> Transform3D:
	var d := c - a
	return Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1)), (a + c) * 0.5)


## Le flange, i collari e i bracci: due MultiMesh per tutta la torre.
func _ferramenta() -> void:
	_ferro = StandardMaterial3D.new()
	_ferro.albedo_color = Color(0.19, 0.17, 0.15)
	_ferro.metallic = 0.6
	_ferro.roughness = 0.55
	var anello := CylinderMesh.new()
	anello.top_radius = _r + 0.05
	anello.bottom_radius = _r + 0.05
	anello.height = 0.055
	anello.radial_segments = 20
	anello.rings = 0
	var asta := CylinderMesh.new()
	asta.top_radius = 0.028
	asta.bottom_radius = 0.028
	asta.height = 1.0
	asta.radial_segments = 8
	asta.rings = 0
	for c: Array in [["FlangeScarichi", anello, _anelli], ["StaffeScarichi", asta, _aste]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = c[1]
		mm.instance_count = c[2].size()
		for i in c[2].size():
			mm.set_instance_transform(i, c[2][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = c[0]
		mi.multimesh = mm
		mi.material_override = _ferro
		mi.set_meta(&"trasformazioni", c[2])
		add_child(mi)


## L'acqua di lei nella vasca [param k], e la sua luce rosa sotto il pelo.
func _acqua(k: int) -> void:
	var d: Dictionary = torre.get("dati")["raccolta"][k]
	var r: Array = d["rett"]
	var v := vasche[k]
	var b := func(q: Array) -> Vector3: return torre.global_transform * Vector3(q[0], q[2], -q[1])
	var c0: Vector3 = b.call([r[0], r[1], 0.0])
	var c1: Vector3 = b.call([r[2], r[3], 0.0])
	v["rett"] = Rect2(Vector2(minf(c0.x, c1.x), minf(c0.z, c1.z)), Vector2(absf(c1.x - c0.x), absf(c1.z - c0.z)))
	v["fondo"] = torre.global_position.y + float(d["fondo"])
	v["pedana"] = torre.global_position.y + float(d["scala"]["z1"])
	var bocca := Marker3D.new()
	bocca.name = "Bocca%d" % k
	add_child(bocca)
	var l: PackedVector3Array = v["linea"]
	bocca.global_position = torre.global_transform * l[l.size() - 1]
	var a := AcquaDiLei.new()
	a.name = "LeiVasca%d" % k
	a.modo = AcquaDiLei.Modo.MANO
	a.pelo = torre.global_position.y + float(d["acqua"])
	a.profondita = clampf(float(d["acqua"]) - float(d["fondo"]), 0.0, 5.0)
	a.partenza_luce = bocca
	a.avviso = avviso
	a.silenzio = silenzio
	a.letale = false
	a.portata = (v["rett"] as Rect2).size.length() * 0.5 + 0.3
	var u := Marker3D.new()
	u.name = "Uscita"
	a.add_child(u)
	a.punti_uscita = [u] as Array[Node3D]
	a.arriva.connect(func(_p: Vector3): _solo_mano())
	add_child(a)
	u.global_position = b.call([(r[0] + r[2]) / 2.0, (r[1] + r[3]) / 2.0, d["acqua"]])
	v["acqua"] = a
	v["uscita"] = u
	var o := OmniLight3D.new()
	o.name = "RosaVasca%d" % k
	o.light_color = ROSA
	o.light_energy = 0.0
	o.omni_range = 5.0
	o.light_specular = 0.0      # (riflessa nel pelo era un puntino: una lampada)
	o.light_volumetric_fog_energy = 2.0
	o.visible = false
	o.set_meta(&"risveglio_ignora", true)
	add_child(o)
	o.global_position = u.global_position + Vector3.UP * 0.30
	v["luce"] = o


## Vero se [param pos] è nella vasca [param k]: nell'acqua o sulla parte bassa della scaletta.
func in_vasca(pos: Vector3, k: int) -> bool:
	var v := vasche[k]
	return (v["rett"] as Rect2).grow(0.2).has_point(Vector2(pos.x, pos.z)) and pos.y > float(v["fondo"]) - 0.5 \
			and pos.y < float(v["pedana"]) - salvo_sotto


## La vasca sotto il prossimo salto di chi sta alla quota [param y] (locale): -1 fuori dalla discesa.
func prossima(y: float) -> int:
	if y > 2.5 or y < -13.2:
		return -1
	return clampi(int(roundf((0.4 - y) / 3.0)), 0, 4)


## Il punto dello scarico [param k] a [param m] metri dal pozzo (nel mondo).
func punto(k: int, m: float) -> Vector3:
	var metri: PackedFloat32Array = vasche[k]["metri"]
	var l: PackedVector3Array = vasche[k]["linea"]
	var i := clampi(metri.bsearch(m), 1, metri.size() - 1)
	return torre.global_transform * l[i - 1].lerp(l[i], clampf((m - metri[i - 1]) / maxf(metri[i] - metri[i - 1], 0.001), 0.0, 1.0))


func _physics_process(delta: float) -> void:
	var p := GameState.player
	if vasche.size() < 5 or p == null or not is_instance_valid(p):
		return
	if fermo:
		for v in vasche:
			if v["acqua"]:
				(v["acqua"] as AcquaDiLei).letale = false
		_muovi(delta, -1, -1)
		return
	var q := torre.global_transform.affine_inverse() * p.global_position
	var dentro_torre := q.x > 20.0 and q.x < 40.2 and q.z > -26.2 and q.z < -3.8 and q.y > -21.0 and q.y < 6.0
	var caduto := -1
	for k in 5:
		var a: AcquaDiLei = vasche[k]["acqua"]
		if a == null:
			return
		var dentro := dentro_torre and in_vasca(p.global_position, k)
		a.letale = letale and dentro
		if dentro and p.is_in_water():
			caduto = k
	_muovi(delta, prossima(q.y) if dentro_torre and not GameState.is_dying else -1, caduto)
	if caduto >= 0 and vasche[caduto]["acqua"].fase == AcquaDiLei.Fase.LONTANA:
		(vasche[caduto]["acqua"] as AcquaDiLei).chiama(vasche[caduto]["uscita"])


## Dove va il battito. [param voluta]: la vasca sotto il prossimo salto; [param caduto]: quella in cui sei (o -1).
func _muovi(delta: float, voluta: int, caduto: int) -> void:
	_t += delta
	var meta := caduto if caduto >= 0 else voluta
	match stato:
		Stato.POZZO:
			if meta >= 0 and (_t > pausa or caduto >= 0):
				_va(Stato.SALE, meta)
		Stato.SALE:
			s += velocita * delta
			if s >= float(vasche[vasca]["lungo"]):
				s = float(vasche[vasca]["lungo"])
				_va(Stato.STA, vasca)
			elif meta != vasca:
				_va(Stato.SCENDE, vasca)      # sei già passato oltre (o sei caduto altrove): torna indietro
		Stato.STA:
			if caduto < 0 and meta != vasca and meta >= 0:
				_bussa(vasca)
			# (passato oltre, aspetta un poco che la vasca ti torni in vista: la mano non bussa mai dove non la vedi)
			var spera := meta >= 0 and meta != vasca and bussate.size() < BUSSA_VOLTE and not vasca in bussate and _t < resta + ASPETTA_VISTA
			if caduto != vasca and not spera and (_t > resta or meta != vasca):
				_va(Stato.SCENDE, vasca)
		Stato.SCENDE:
			s -= velocita * 1.3 * delta
			if s <= 0.0:
				s = 0.0
				_va(Stato.POZZO, vasca)
	# il battito, col colpo sordo quando passa vicino
	_colpo += delta
	if _colpo > 0.78:
		_colpo = 0.0
		_battito = 1.0
		if stato != Stato.POZZO:
			Audio.suona(&"lei_sale_scarico", punto(vasca, s))
	_battito *= exp(-4.5 * delta)
	_mostra(delta)


## Il corpo di lei è uno per tutto il gioco: qui le si aggiunge (una volta) chi lo raccoglie quando esce da queste vasche.
func _solo_mano() -> void:
	var lei := AcquaDiLei._lei
	if lei == null or not is_instance_valid(lei):
		return
	var sk := lei.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	var m := sk.get_node_or_null(^"SoloMano") as SoloMano
	if m == null:
		m = SoloMano.new()
		m.name = "SoloMano"
		sk.add_child(m)
	m.acque = vasche.map(func(v): return v["acqua"])


## Sei passato e lei era lì sotto: esce una mano sola, batte sul bordo e torna giù. Non prende: è un «peccato».
func _bussa(k: int) -> void:
	var a: AcquaDiLei = vasche[k]["acqua"]
	var p := GameState.player
	if bussate.size() >= BUSSA_VOLTE or k in bussate or a.fase != AcquaDiLei.Fase.LONTANA or p == null:
		return
	# (chi sta cadendo nella vasca passa per le stesse quote: vale solo in piedi, fuori)
	if not p.is_on_floor() or p.is_in_water() or in_vasca(p.global_position, k):
		return
	var dove := _bordo(k, p.global_position + Vector3.UP * 1.6)
	if dove == Transform3D.IDENTITY:
		return
	if not vasche[k].has("bordo"):
		var m := Marker3D.new()
		m.name = "Bordo%d" % k
		add_child(m)
		vasche[k]["bordo"] = m
	var b: Marker3D = vasche[k]["bordo"]
	# (il braccio esce da dentro: inclinato, il gomito resta sotto il pelo)
	b.global_transform = dove * Transform3D(Basis(Vector3.RIGHT, INCLINATA), Vector3.ZERO)
	a.avviso = 0.9
	a.spegnimento = 0.2
	a.silenzio = 0.2
	if not a.chiama(b):
		return
	bussate.append(k)
	a.uscita.connect(func():
		await get_tree().create_timer(AcquaDiLei.MANO_SBATTE + 0.25, false).timeout
		if is_instance_valid(a) and a.is_inside_tree():
			Audio.suona(&"bussata_corta", b.global_position, 2.0), CONNECT_ONE_SHOT)
	a.tornata_sotto.connect(func():
		a.avviso = avviso
		a.spegnimento = 1.0
		a.silenzio = silenzio, CONNECT_ONE_SHOT)


## Il punto del bordo della vasca [param k] che si vede meglio da [param occhi]: il lato libero più vicino. +Z verso fuori.
## Identità: da lì non se ne vede nessuno.
func _bordo(k: int, occhi: Vector3) -> Transform3D:
	var r: Rect2 = vasche[k]["rett"]
	var c := r.get_center()
	var y: float = (vasche[k]["acqua"] as AcquaDiLei).pelo + 0.12
	var spazio := torre.get_world_3d().direct_space_state
	var meglio := Transform3D.IDENTITY
	var tanto := INF
	for l: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var q := c + l * (r.size * 0.5 - Vector2.ONE * 0.06)
		var punto := Vector3(q.x, y, q.y)
		var d := occhi.distance_to(punto)
		if not spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhi, punto + Vector3.UP * 0.25, Layers.WORLD)).is_empty():
			continue
		if d < tanto:
			tanto = d
			var z := Vector3(l.x, 0.0, l.y)
			meglio = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), punto)
	return meglio


func _va(a: Stato, k: int) -> void:
	stato = a
	vasca = k
	_t = 0.0


func _mostra(delta: float) -> void:
	var piu: OmniLight3D = null
	for k in 5:
		var qui := k == vasca and stato != Stato.POZZO
		var m: ShaderMaterial = vasche[k]["materiale"]
		m.set_shader_parameter(&"lei_s", s if qui else -100.0)
		m.set_shader_parameter(&"lei_forza", 1.0 if qui else 0.0)
		m.set_shader_parameter(&"battito", _battito)
		var o: OmniLight3D = vasche[k]["luce"]
		var vuole := LUCE_VASCA * (0.75 + 0.25 * _battito) if qui and stato == Stato.STA else 0.0
		o.light_energy = lerpf(o.light_energy, vuole, 1.0 - exp(-3.5 * delta))
		o.visible = o.light_energy > 0.02
		if o.light_energy > float(piu.light_energy if piu else 0.0):
			piu = o
	# l'acqua si accende dov'è lei (una vasca per volta: la più accesa)
	var acqua := load(SalaTorre.ACQUA) as ShaderMaterial
	var c := piu.global_position if piu else Vector3.DOWN * 1000.0
	acqua.set_shader_parameter(&"lei_punto", Vector4(c.x, c.y, c.z, piu.light_energy / LUCE_VASCA * ACQUA_ACCESA if piu and piu.visible else 0.0))


func _exit_tree() -> void:
	(load(SalaTorre.ACQUA) as ShaderMaterial).set_shader_parameter(&"lei_punto", Vector4(0.0, -1000.0, 0.0, 0.0))


## Vero quando sotto il prossimo salto c'è lei (per gli altri: la sigla, gli aiuti).
func sotto_di_te() -> bool:
	return stato == Stato.STA
