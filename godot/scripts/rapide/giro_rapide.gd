class_name GiroRapide
extends Node3D
## La scena madre: la notte, l'onda, e il giro che offre lei. Cade il sole; tre secondi di niente; il cratere; l'onda ti alza col
## gommone. Dentro il vulcano c'è un gorgo e in mezzo, ferma, lei. Le giri intorno e lei gira con te. Ferma il gommone con un dito,
## prende la cintura del tuo posto (da bambino: non ti arriva), la guarda, prende quella del posto accanto e le aggancia insieme. Due
## colpetti. Poi ti spinge. Fuori tutta l'attrazione è accesa. Il nastro ti porta su; la cintura la slacci tu.
## La camera non si gira mai da sola: gira il gommone, e lei gli sta davanti. Tutto è funzione del tempo ([method metti]).

signal iniziato
signal arrivato_in_cima
signal slacciato

enum Fase { NIENTE, BELLO, NOTTE, GIRO, NASTRO, FATTO }

## La notte (s): il sole cade, le fiamme si afflosciano, il nero, il cratere, l'onda.
## Prima di cadere: tutto si accende, tutto sta fermo, troppo bello. Come una lampadina un attimo prima di bruciarsi.
const BELLO := 3.4
const NERO := 1.4
## Nel nero, l'ultimo lampo: è in piedi.
const IN_PIEDI := 2.5
const CRATERE := 4.4
const ONDA := 5.2
const VELOCITA_ONDA := 5.5
## Quanto accendono il cratere, la bocca del vulcano e il suo riverbero nella gola (scheda dello stile, 6), e quanto di più nel colpo.
const LAVA := 2.6
const BOCCA := 2.6
const GOLA := 1.6
const COLPO := Vector3(1.1, 1.6, 1.9)
## Il vulcano batte come un cuore: due colpi vicini e una pausa. Fra un battito e l'altro è buio; nel colpo si leggono la riva, gli spigoli e
## il gommone. Mai più di due colpi al secondo; con «riduci i lampi» una luce sola che sale e scende piano.
const BATTE := 1.7
const SECONDO_COLPO := 0.40
## Il giro (s): vedi _tabella.
const TOCCA := 15.1
const SPINTA := 20.5
const SALTO := 25.1
const FUORI_DAL_VULCANO := 22.3
const GALLEGGIA := 28.1
const SU := 47.1
## Quando le mani di lei entrano nel gommone: quanto salgono i gomiti, e di quanto si alza lei (m), perché gli avambracci passino sopra la gomma.
const GOMITO_SU := 0.25
const RIALZO := 0.38
## Quanto si può guardare di lato, seduti (rad).
const SGUARDO := 1.22

var zona: RapideGioco
var gommone: GommoneRapide
var fase := Fase.NIENTE
var t := 0.0
var curva := Curve3D.new()
var seduto := false
var luce_lava: OmniLight3D
## Il rosso che esce dalla bocca del vulcano, sul gommone e sulla gola (senza ombra).
var luce_bocca: OmniLight3D
var luce_gola: OmniLight3D
var m_onda: ShaderMaterial
var m_gorgo: ShaderMaterial
var _acque: Array[Node3D] = []
var _nastro: Node3D
var _cinture: Array[MeshInstance3D] = []
var _m_cintura: StandardMaterial3D
var _s := PackedVector2Array()        # (tempo, metri lungo la corsa)
var _yaw := 0.0
var _yaw_prima := 0.0
var _fatti := {}
var _lapilli: GPUParticles3D
var _slacci: Interactable
var _clic := 0
var _lampada: Node3D
var _luce_uscita: OmniLight3D
var _rossa_nastro: OmniLight3D
var _ridotto := false
var _entra := 0.0
var _salta := 0.0
var _scivolo := 1.0          # quanti metri mancano alla fine quando si arriva sull'orlo
var _lunga_gola := 0.0
var _tende: Array[Node3D] = []


func prepara(z: RapideGioco) -> void:
	zona = z
	curva.bake_interval = 0.1
	for q in PiantaRapide.dati()["corsa"]:
		curva.add_point(Vector3(q[0], q[2], q[1]))
	# curve morbide
	for i in range(1, curva.point_count - 1):
		var d := (curva.get_point_position(i + 1) - curva.get_point_position(i - 1)) / 6.0
		if i > 55:
			d.y = 0.0
		curva.set_point_in(i, -d)
		curva.set_point_out(i, d)
	_tabella()
	gommone = GommoneRapide.new()
	gommone.name = "GommoneGiallo"
	add_child(gommone)
	gommone.costruisci(z.guscio, Color(0.95, 0.72, 0.10))
	gommone.transform = Transform3D(Basis(Vector3.UP, 0.4), Vector3(17.4, z.guscio.a_terra(17.4, 25.2, -1.0) + 0.02, 25.2))
	await z.respiro()
	_acqua_del_giro()
	await z.respiro()
	await _nastro_e_balcone()
	await z.respiro()
	# (niente ombre: la prima sta chiusa dentro il vulcano, le altre due sono riverberi e arrivano a pochi metri)
	luce_lava = OmniLight3D.new()
	luce_lava.name = "LuceCratere"
	luce_lava.light_color = Color(1.0, 0.20, 0.05)
	luce_lava.omni_range = 12.0
	luce_lava.omni_attenuation = 1.5
	luce_lava.light_volumetric_fog_energy = 2.0
	luce_lava.set_meta(&"risveglio_ignora", true)
	luce_lava.visible = false
	add_child(luce_lava)
	luce_bocca = OmniLight3D.new()
	luce_bocca.name = "LuceBocca"
	luce_bocca.light_color = Color(1.0, 0.19, 0.045)
	luce_bocca.omni_range = 12.0
	luce_bocca.light_volumetric_fog_energy = 2.5
	luce_bocca.omni_attenuation = 1.3
	luce_bocca.position = Vector3(13.7, 0.6, 18.6)
	luce_bocca.visible = false
	luce_bocca.set_meta(&"risveglio_ignora", true)
	add_child(luce_bocca)
	# il cratere acceso si riverbera nella gola, appena: si vede da che parte arriva l'onda
	luce_gola = OmniLight3D.new()
	luce_gola.name = "LuceGola"
	luce_gola.light_color = Color(1.0, 0.21, 0.06)
	luce_gola.omni_range = 10.0
	luce_gola.omni_attenuation = 1.3
	luce_gola.position = Vector3(26.0, 3.2, 24.4)
	luce_gola.visible = false
	luce_gola.set_meta(&"risveglio_ignora", true)
	add_child(luce_gola)
	_fai_lapilli()
	_m_cintura = StandardMaterial3D.new()
	_m_cintura.albedo_color = Color(0.80, 0.33, 0.08)
	_m_cintura.roughness = 0.8
	_m_cintura.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 3:
		var c := MeshInstance3D.new()
		c.name = "Cintura%d" % i
		c.mesh = ImmediateMesh.new()
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gommone.add_child(c)
		_cinture.append(c)
	_slacci = Interactable.new()
	_slacci.name = "Slaccia"
	_slacci.prompt = "Slaccia"
	_slacci.enabled = false
	var f := CollisionShape3D.new()
	var b := SphereShape3D.new()
	b.radius = 0.35
	f.shape = b
	_slacci.add_child(f)
	gommone.add_child(_slacci)
	_slacci.interacted.connect(func(_b: Node) -> void: slaccia())


## I lapilli del cratere: scintille di carta stagnola su un ventilatore, come tutto qui. Ricadono sul cono e si spengono.
func _fai_lapilli() -> void:
	_lapilli = GPUParticles3D.new()
	_lapilli.name = "Lapilli"
	_lapilli.amount = 120
	_lapilli.lifetime = 2.6
	_lapilli.randomness = 0.7
	_lapilli.emitting = false
	_lapilli.local_coords = false
	_lapilli.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lapilli.visibility_aabb = AABB(Vector3(-8, -8, -8), Vector3(16, 16, 16))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 1.1
	m.direction = Vector3.UP
	m.spread = 32.0
	m.initial_velocity_min = 2.5
	m.initial_velocity_max = 6.8
	m.gravity = Vector3(0, -6.5, 0)
	m.damping_min = 0.2
	m.damping_max = 0.8
	m.scale_min = 0.35
	m.scale_max = 1.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.80, 0.35))
	g.set_color(1, Color(0.25, 0.01, 0.0, 0.0))
	g.add_point(0.35, Color(1.0, 0.34, 0.05))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	_lapilli.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var s := ShaderMaterial.new()
	s.shader = load("res://assets/rapide/shader/lapillo.gdshader")
	q.material = s
	_lapilli.draw_pass_1 = q
	_lapilli.position = Vector3(22.0, 4.4, 11.0)
	add_child(_lapilli)


## Quando si è dove: metri lungo la corsa. Il giro dura quanto dura la scena, non quanto è lunga la strada.
func _tabella() -> void:
	var l := curva.get_baked_length()
	# (il cerchio ripassa di lì dopo un giro: vale il primo passaggio)
	var entra := 0.0
	var dm := INF
	for i in 180:
		var d := curva.sample_baked(i * 0.1).distance_to(Vector3(17.8, -2.6, 11.0))
		if d < dm:
			dm = d
			entra = i * 0.1
	# (il cerchio passa più volte vicino agli stessi punti: si contano i metri, non il punto più vicino)
	var cerchio := deg_to_rad(490.0) * 4.2
	# (con «meno movimento» un giro in meno: dall'entrata si salta allo stesso punto dopo 360 gradi, e in 0,4 giri si è fuori)
	_ridotto = bool(Preferenze.valore(&"meno_movimento"))
	_entra = entra
	while _scivolo < 16.0 and curva.sample_baked(l - _scivolo, true).y < curva.sample_baked(entra, true).y - 0.08:
		_scivolo += 0.25
	_salta = deg_to_rad(360.0) * 4.2 if _ridotto else 0.0
	var esce := entra + cerchio - _salta
	l -= _salta
	var orlo := l - 7.6
	_s = PackedVector2Array([Vector2(0, 0), Vector2(1.0, 1.2), Vector2(4.0, entra), Vector2(TOCCA - 0.9, esce - 2.6), Vector2(TOCCA, esce - 1.9), Vector2(SPINTA, esce - 1.9),
			Vector2(SPINTA + 0.8, esce + 0.2), Vector2(SALTO - 0.8, orlo), Vector2(SALTO, orlo + 3.0), Vector2(GALLEGGIA, l)])
	if _ridotto:
		# (niente strappo sull'orlo: gli ultimi metri a passo costante)
		_s.remove_at(_s.size() - 2)
		_s.remove_at(_s.size() - 2)


## I metri al tempo [param x], morbidi (Hermite monotona).
func metri(x: float) -> float:
	if x <= 0.0:
		return 0.0
	for i in _s.size() - 1:
		var a := _s[i]
		var b := _s[i + 1]
		if x <= b.x:
			var h := b.x - a.x
			var m := (b.y - a.y) / h
			var ma := 0.0 if i == 0 else _pend(i, m)
			var mb := 0.0 if i + 2 >= _s.size() else _pend(i + 1, m)
			var u := (x - a.x) / h
			return (2 * u * u * u - 3 * u * u + 1) * a.y + (u * u * u - 2 * u * u + u) * h * ma + (-2 * u * u * u + 3 * u * u) * b.y + (u * u * u - u * u) * h * mb
	return _s[_s.size() - 1].y


func _pend(i: int, _m: float) -> float:
	var p := (_s[i].y - _s[i - 1].y) / (_s[i].x - _s[i - 1].x)
	var q := (_s[i + 1].y - _s[i].y) / (_s[i + 1].x - _s[i].x)
	return 0.0 if p <= 0.001 or q <= 0.001 else 2.0 * p * q / (p + q)


# --- Le cose ------------------------------------------------------------------------------------------------------------

func _nastro_lungo(punti: PackedVector3Array, largo: float, su: float, da_m := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Curve3D.new()
	for p in punti:
		c.add_point(p)
	for i in range(1, c.point_count - 1):
		var d := (c.get_point_position(i + 1) - c.get_point_position(i - 1)) / 6.0
		c.set_point_in(i, -d)
		c.set_point_out(i, d)
	var n := int(c.get_baked_length() / 0.22)
	for j in n + 1:
		var m := c.get_baked_length() * j / n
		var p := c.sample_baked(m)
		var d := (c.sample_baked(minf(m + 0.1, c.get_baked_length())) - c.sample_baked(maxf(m - 0.1, 0.0)))
		var lato := Vector3(-d.z, 0, d.x).normalized()
		for i in 13:
			st.set_uv(Vector2(i / 12.0, m + da_m))
			st.add_vertex(p + lato * (i / 12.0 - 0.5) * largo + Vector3.UP * su)
	for j in n:
		for i in 12:
			var a := j * 13 + i
			for k in [a, a + 1, a + 13, a + 1, a + 14, a + 13]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m_onda
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	mi.name = "Acqua_onda%d" % _acque.size()
	add_child(mi)
	_acque.append(mi)
	return mi


func _acqua_del_giro() -> void:
	m_onda = ShaderMaterial.new()
	m_onda.shader = load("res://assets/rapide/shader/onda.gdshader")
	m_gorgo = ShaderMaterial.new()
	m_gorgo.shader = load("res://assets/rapide/shader/gorgo.gdshader")
	for m in [m_onda, m_gorgo]:
		m.set_shader_parameter(&"rap_origine", zona.global_position)
	# la gola: l'onda scende da F1 al gommone; poi il canale fino al vulcano
	var g := PiantaRapide.strada("GOLA")
	var via := PackedVector3Array()
	for i in g.size():
		if i in [1, 2, 4, 5]:
			continue
		via.append(g[i] + Vector3.UP * 0.30)
	_nastro_lungo(via, 3.9, 0.0)
	var c := Curve3D.new()
	for p in via:
		c.add_point(p)
	_lunga_gola = c.get_baked_length()
	var pelo := -2.6
	_nastro_lungo(PackedVector3Array([Vector3(17.6, pelo, 25.4), Vector3(14.2, pelo, 21.6), Vector3(13.4, pelo, 18.2), Vector3(14.6, pelo, 14.4), Vector3(16.6, pelo, 12.0)]), 4.0, 0.02, _lunga_gola - 0.5)
	# fuori dal vulcano, sotto gli scogli, fino all'orlo e giù
	var fuori := PackedVector3Array()
	var q: Array = PiantaRapide.dati()["corsa"]
	for i in range(53, q.size() - 2):
		fuori.append(Vector3(q[i][0], q[i][2] + 0.02, q[i][1]))
	_nastro_lungo(fuori, 3.4, 0.0, _lunga_gola + 12.0)
	var fondo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9.0, 3.1)
	fondo.mesh = pm
	fondo.material_override = zona.guscio.m_acqua
	fondo.position = Vector3(28.8, -5.9, -10.05)
	fondo.name = "Acqua_fondo"
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fondo)
	var gorgo := MeshInstance3D.new()
	gorgo.name = "Acqua_gorgo"
	var k := zona.guscio._griglia(64, 22, func(u: float, w: float) -> Vector3: return Vector3(cos(u * TAU), 0, sin(u * TAU)) * 6.9 * w, true)
	gorgo.mesh = k
	gorgo.material_override = m_gorgo
	gorgo.position = Vector3(22, pelo, 11)
	add_child(gorgo)
	_acque.append(gorgo)
	# la cascata all'uscita del vulcano: due tende d'acqua che si aprono
	for a in _acque:
		a.visible = false


func _nastro_e_balcone() -> void:
	_nastro = Node3D.new()
	_nastro.name = "Nastro"
	add_child(_nastro)
	var d: Dictionary = PiantaRapide.dati()["NASTRO"]
	var a := Vector3(d["da"][0], d["da"][1], d["da"][2])
	var b := Vector3(d["a"][0], d["a"][1], d["a"][2])
	var v := b - a
	var base := Basis.looking_at(v.normalized(), Vector3.UP)
	var gomma := StandardMaterial3D.new()
	gomma.albedo_color = Color(0.045, 0.045, 0.05)
	gomma.roughness = 0.75
	var muro: Material = load("res://assets/fiume_lento/mat_cemento.tres")
	var letto := BoxMesh.new()
	letto.size = Vector3(1.9, 0.12, v.length() + 1.0)
	var l := zona.guscio._mesh(letto, gomma, (a + b) * 0.5 - base.y * 0.09, true, _nastro)
	l.basis = base
	var st := StaticBody3D.new()
	st.collision_layer = Layers.WORLD
	var f := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = letto.size
	f.shape = bs
	st.add_child(f)
	_nastro.add_child(st)
	st.transform = Transform3D(base, (a + b) * 0.5 - base.y * 0.10)
	for i in 36:
		var t2 := BoxMesh.new()
		t2.size = Vector3(1.97, 0.07, 0.09)
		var r := zona.guscio._mesh(t2, gomma, a + v * i / 36.0, false, _nastro)
		r.basis = base
		r.set_meta(&"i", i)
		_tende.append(r)
	for s in [-1.0, 1.0]:
		var g := BoxMesh.new()
		g.size = Vector3(0.14, 0.5, v.length() + 1.0)
		var r := zona.guscio._mesh(g, zona.guscio._legno, (a + b) * 0.5 + Vector3(0, 0.10, s * 1.05), true, _nastro)
		r.basis = base
	await zona.respiro()
	# la galleria: pavimento di cemento, muro di fuori, soffitto
	# (il muro di dentro ha il buco da cui arriva il canale, x 31-34, e si ferma sotto la terrazza)
	for q in [[Vector3(33.4, 0.3, 3.2), Vector3(16.7, -6.6, -10.05)], [Vector3(33.4, 16.5, 0.3), Vector3(16.7, 1.6, -11.72)], [Vector3(23.6, 9.6, 0.3), Vector3(18.9, -2.0, -8.42)], [Vector3(0.3, 16.0, 3.4), Vector3(33.5, 1.2, -10.05)]]:
		var bx := BoxMesh.new()
		bx.size = q[0]
		zona.guscio._mesh(bx, muro, q[1], true, _nastro).name = "Muro"
		zona.guscio.scatola(bx.size, q[1], &"cemento")
	# il muro della nave, con le due porte: l'entrata (z 0) e l'uscita (z -7,08)
	for q in [[Vector3(0.3, 16.0, 5.88), Vector3(-0.1, 1.5, -3.54)], [Vector3(0.3, 16.0, 33.4), Vector3(-0.1, 1.5, 17.3)], [Vector3(0.3, 13.8, 1.2), Vector3(-0.1, 9.1, 0)], [Vector3(0.3, 6.5, 1.2), Vector3(-0.1, -3.25, 0)]]:
		var bx := BoxMesh.new()
		bx.size = q[0]
		zona.guscio._mesh(bx, muro, q[1], true, _nastro).name = "Muro"
		zona.guscio.scatola(bx.size, q[1], &"cemento")
	for q in [[Vector3(0.3, 9.5, 1.2), Vector3(-0.1, -1.14, -7.08)], [Vector3(0.3, 4.0, 1.2), Vector3(-0.1, 7.83, -7.08)], [Vector3(0.3, 16.0, 4.2), Vector3(-0.1, 1.5, -9.78)]]:
		var bx := BoxMesh.new()
		bx.size = q[0]
		zona.guscio._mesh(bx, muro, q[1], true, _nastro).name = "Muro"
		zona.guscio.scatola(bx.size, q[1], &"cemento")
	await zona.respiro()
	# tre lampade lungo la salita, attaccate al muro di fuori: due sono morte, quella di mezzo è una rossa d'emergenza
	for i in 3:
		var q := a.lerp(b, 0.12 + 0.36 * i) + Vector3(0, 1.9, -1.52)
		var lm := LampadaMuro.monta(self, q, Vector3(0, -0.4, 1))
		lm.name = "LampadaNastro%d" % i
		if i == 1:
			_rossa_nastro = _luce_rossa(lm.position + Vector3(0, -0.15, 0.35))
			_rossa_nastro.visible = false
	# la lampada a gabbia sopra l'uscita: si accende quando il nastro ti porta su. Da sotto è il puntino verso cui si va
	_lampada = zona.guscio.gabbia_a_muro(self, "LampadaGabbiaUscita", Vector3(0.05, 3.62 + 2.62, -7.08), Vector3.RIGHT)
	_luce_uscita = OmniLight3D.new()
	_luce_uscita.name = "LuceUscita"
	_luce_uscita.light_color = Color(1.0, 0.76, 0.50)
	_luce_uscita.light_energy = 1.6
	_luce_uscita.omni_range = 11.0
	_luce_uscita.omni_attenuation = 1.3
	_luce_uscita.position = Vector3(0.70, 3.62 + 2.45, -7.08)
	_luce_uscita.distance_fade_enabled = true
	_luce_uscita.distance_fade_begin = 30.0
	_luce_uscita.visible = false
	_luce_uscita.set_meta(&"risveglio_ignora", true)
	add_child(_luce_uscita)
	# lo sbarco: dal nastro alla terrazza
	var sb := BoxMesh.new()
	sb.size = Vector3(5.7, 0.3, 3.4)
	zona.guscio._mesh(sb, muro, Vector3(3.0, 3.45, -10.0), true, _nastro).name = "Pavimento_sbarco"
	zona.guscio.scatola(sb.size, Vector3(3.0, 3.45, -10.0), &"cemento")
	# la soglia della porta T: contro il muro la roccia scende fino a 25 cm sotto, il pianerottolo la pareggia
	var so := BoxMesh.new()
	so.size = Vector3(2.5, 0.5, 2.5)
	zona.guscio._mesh(so, muro, Vector3(1.05, 3.37, -7.10), true, _nastro).name = "Pavimento_soglia"
	zona.guscio.scatola(so.size, Vector3(1.05, 3.37, -7.10), &"cemento")
	for q in [[Vector3(5.9, 3.55, -2.6), 90.0], [Vector3(5.9, 3.55, -4.6), 90.0], [Vector3(5.9, 3.55, -6.6), 90.0], [Vector3(5.9, 3.55, -0.6), 90.0]]:
		zona.guscio.modello("corrimano_bambu", q[0], q[1], 0.97)
		zona.guscio.scatola(Vector3(0.1, 1.0, 2.0), q[0] + Vector3.UP * 0.5, &"legno")


## Una rossa d'emergenza come quelle della sala (scheda dello stile, 3.4), nelle coordinate del giro.
func _luce_rossa(dove: Vector3) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.name = "LuceRossa"
	o.light_color = Color(1.0, 0.035, 0.02)
	o.light_energy = ROSSA
	o.omni_range = 7.0
	o.omni_attenuation = 1.8
	o.light_volumetric_fog_energy = 2.2
	o.position = dove
	o.set_meta(&"risveglio_ignora", true)
	add_child(o)
	return o


const ROSSA := 5.5


# --- La notte -------------------------------------------------------------------------------------------------------------

func comincia() -> void:
	if fase != Fase.NIENTE:
		return
	_tabella()
	fase = Fase.BELLO
	t = 0.0
	Regista.copione(&"rapide_notte", true)
	zona._in_scena = true
	zona.lei.mostra(false)
	zona.luce_di_scena(Vector3.ZERO, 0.0, 0.0)
	for k in zona.specchi:
		(zona.specchi[k] as AcquaDiLei).lascia()
		(zona.specchi[k] as AcquaDiLei).abilitata = false
	iniziato.emit()
	Audio.suona(&"orecchio_nenia", zona.sole.luce, -8.0, 0.8)


## Il momento prima, a [param s] secondi (0-BELLO): la brace cresce, le tre lucine si accendono una dopo l'altra, le fiammelle nell'acqua
## tornano intere. Negli ultimi tre decimi un tremito (uno solo: mai più di tre colpi di luce al secondo). Poi la catena corre.
func _bello(s: float) -> void:
	var k := smoothstep(0.0, 2.6, s)
	var trema := 1.0 - 0.6 * smoothstep(BELLO - 0.36, BELLO - 0.30, s) * (1.0 - smoothstep(BELLO - 0.24, BELLO - 0.16, s))
	if bool(Grafica.valore("riduci_lampi")):
		trema = 1.0
	zona.sole.forza = (1.0 + 0.55 * k) * trema
	for i in GuscioRapide.LUCINE_VIVE.size():
		zona.guscio.lucina(i, smoothstep(0.4 + 0.6 * i, 0.9 + 0.6 * i, s) * trema)
	zona.luce_di_scena(Vector3(0, -90, 0), 0.001, k)
	if s > BELLO - 0.35 and _una(&"lampadina"):
		Audio.suona(&"corrente_salta", zona.sole.luce, 2.0, 0.8)


func _cade() -> void:
	fase = Fase.NOTTE
	t = 0.0
	zona.sole.forza = 1.0
	zona.luce_di_scena(Vector3.ZERO, 0.0, 0.0)
	# le lucine muoiono una alla volta: tre scatti, più in fretta del sole
	var spegne := create_tween()
	var ultima := GuscioRapide.LUCINE_VIVE.size() - 1
	for i in ultima + 1:
		spegne.tween_callback(func() -> void:
			zona.guscio.lucina(ultima - i, 0.0)
			Audio.suona(&"lucina_tic", zona.guscio.posto_lucine(ultima - i), 4.0, 0.8 + 0.08 * i))
		spegne.tween_interval(0.13)
	Audio.suona(&"sole_cade", zona.sole.luce)
	zona.sole.cadi()
	zona.fa_notte()
	get_tree().create_timer(NERO, false).timeout.connect(func() -> void: Audio.silenzio(3.0))


func _una(k: StringName) -> bool:
	if _fatti.has(k):
		return false
	_fatti[k] = true
	return true


func _physics_process(delta: float) -> void:
	if fase == Fase.NIENTE or fase == Fase.FATTO:
		return
	t += delta
	match fase:
		Fase.BELLO:
			_bello(t)
			if t >= BELLO:
				_cade()
		Fase.NOTTE:
			_notte(t)
			var p := zona.piedi()
			# l'onda ti raggiunge: chi non è salito viene sollevato per lo zaino e messo a sedere
			var arriva := ONDA + (_lunga_gola + 0.5) / VELOCITA_ONDA
			var su := gommone.a_bordo(GameState.player.global_position)
			var preso := false
			if p != Vector3.INF and t > ONDA:
				preso = _strada_gola(p) < (t - ONDA) * VELOCITA_ONDA - 0.4
			if t > arriva or (su and t > arriva - 0.6) or preso:
				_siedi()
				fase = Fase.GIRO
				t = 0.0 if t > arriva - 0.7 else -(arriva - t)
				Audio.suona(&"atterraggio_acqua", gommone, 4.0, 0.6)
		Fase.GIRO:
			_notte(maxf(ONDA + (_lunga_gola + 0.5) / VELOCITA_ONDA + t, 0.0))
			metti(t)
			if t >= GALLEGGIA:
				fase = Fase.NASTRO
		Fase.NASTRO:
			metti(t)
			if t >= SU and _una(&"cima"):
				_slacci.enabled = true
				arrivato_in_cima.emit()
	_guarda_col_gommone()


## Quanti metri di gola ha già alle spalle chi sta in [param p] (dalla bocca, F1).
func _strada_gola(p: Vector3) -> float:
	var g := PiantaRapide.strada("GOLA")
	var c := Curve3D.new()
	for i in g.size():
		c.add_point(Vector3(g[i].x, 0, g[i].z))
	return c.get_closest_offset(Vector3(p.x, 0, p.z))


## Il cratere, le fiamme afflosciate, l'onda che scende: a [param s] secondi dalla caduta.
func _notte(s: float) -> void:
	var aria := 1.0 - smoothstep(0.5, 1.5, s)
	for f in zona.guscio.fiamme:
		f.set_instance_shader_parameter(&"aria", aria)
	zona.guscio.fuoco(aria)
	if s > IN_PIEDI and s < CRATERE and fase == Fase.NOTTE and _una(&"in_piedi"):
		zona.sole.lampeggia(SoleFinto.POSA_IN_PIEDI)
	if s > CRATERE and _una(&"cratere"):
		Audio.suona(&"cratere_apre", luce_lava)
	# (il faro cadendo si porta via tutte le lampade: è il nero. Con la corrente del cratere tornano le rosse, la gabbia della pedana no)
	zona.guscio.rosse(smoothstep(CRATERE + 0.5, CRATERE + 0.6, s), 0.0)
	_rossa_nastro.visible = s > CRATERE + 0.5
	var k := smoothstep(CRATERE, CRATERE + 0.7, s)
	luce_lava.visible = k > 0.01
	luce_lava.position = Vector3(22.0, 4.6, 11.0)
	luce_bocca.visible = luce_lava.visible
	luce_gola.visible = luce_lava.visible
	_lapilli.emitting = k > 0.3 and fase != Fase.FATTO
	zona.guscio.m_roccia.set_shader_parameter(&"lava", k)
	_acceso = k
	_batti(battito(s - CRATERE, bool(Grafica.valore("riduci_lampi"))))
	if s > ONDA:
		if _una(&"onda"):
			for a in _acque:
				a.visible = true
			# (nel suono il fronte arriva a 4,2 s: si intona sul tempo vero della gola)
			Audio.suona(&"onda_gola", null, 0.0, clampf(4.2 * VELOCITA_ONDA / _lunga_gola, 0.85, 1.15))
		var f := (s - ONDA) * VELOCITA_ONDA
		m_onda.set_shader_parameter(&"fronte", f)
		m_onda.set_shader_parameter(&"rosa", clampf(1.0 - (f - _lunga_gola) / 14.0, 0.0, 1.0))
		m_gorgo.set_shader_parameter(&"forza", smoothstep(_lunga_gola + 4.0, _lunga_gola + 14.0, f))
		zona.guscio.m_roccia.set_shader_parameter(&"piena", -2.3 if f > _lunga_gola else -90.0)


## Quanto è acceso il vulcano (0-1), e il battito di adesso ([param b], 0-1) su tutto quello che accende.
var _acceso := 0.0
var _t_batte := 0.0


func _batti(b: float) -> void:
	if zona.sole.in_colpo():
		b = 0.0
	luce_lava.light_energy = LAVA * _acceso * (1.0 + COLPO.x * b)
	luce_bocca.light_energy = BOCCA * _acceso * (1.0 + COLPO.y * b)
	luce_gola.light_energy = GOLA * _acceso * (1.0 + COLPO.z * b)
	zona.guscio.m_roccia.set_shader_parameter(&"batte", b)


## Il battito a [param s] secondi dal primo colpo; [param piano]: con «riduci i lampi».
static func battito(s: float, piano := false) -> float:
	if s < 0.0:
		return 0.0
	if piano:
		return 0.5 * pow(sin(PI * fmod(s, BATTE * 2.0) / (BATTE * 2.0)), 2.0)
	var f := fmod(s, BATTE)
	return maxf(_colpo(f), 0.75 * _colpo(f - SECONDO_COLPO))


static func _colpo(f: float) -> float:
	return 0.0 if f < 0.0 else smoothstep(0.0, 0.09, f) * exp(-maxf(f - 0.09, 0.0) * 5.0)


## Sul nastro e dalla terrazza il vulcano continua a battere.
func _process(delta: float) -> void:
	if fase < Fase.NASTRO or _acceso <= 0.0 or not is_visible_in_tree():
		return
	_t_batte += delta
	_batti(battito(_t_batte, bool(Grafica.valore("riduci_lampi"))))


func _siedi() -> void:
	var p := GameState.player
	if p == null or seduto:
		return
	seduto = true
	_mani(p, true)
	p.set_physics_process(false)
	p.velocity = Vector3.ZERO
	_yaw_prima = gommone.global_rotation.y + PI


## Seduto, la lancia sta appesa: le mani sono libere e davanti c'è lei.
func _mani(p: Player, libere: bool) -> void:
	var c := p.find_child("Corpo", true, false)
	if c is Corpo:
		(c as Corpo).lancia(Corpo.Lancia.APPESA if libere else Corpo.Lancia.AUTO)


## Il giocatore gira col gommone; guarda dove vuole, fino a 70 gradi per parte. Nei primi secondi, mentre l'onda lo mette a sedere, il
## corpo si gira verso la prua, e lo sguardo con lui: da lì in poi la camera non si muove mai da sola.
func _guarda_col_gommone() -> void:
	if not seduto or GameState.player == null:
		return
	var p := GameState.player
	var prua := gommone.global_rotation.y + PI
	var scarto := wrapf(p.yaw - _yaw_prima, -PI, PI)
	if fase == Fase.GIRO and t < 3.2:
		scarto *= exp(-get_physics_process_delta_time() * 2.2)
	p.set_look(prua + clampf(scarto, -SGUARDO, SGUARDO), clampf(p.pitch * (0.97 if t < 3.2 else 1.0), -1.0, 0.8))
	_yaw_prima = prua
	p.global_position = posto()
	p.velocity = Vector3.ZERO


## Dove stanno i piedi di chi è seduto (mondo): gli occhi restano a 1,26 m dal fondo del gommone.
func posto() -> Vector3:
	return gommone.global_transform * Vector3(0.0, 0.0, 0.05) + Vector3.UP * (1.26 - 1.6)


# --- Il giro ----------------------------------------------------------------------------------------------------------------

## Tutto a [param x] secondi dall'onda: gommone, lei, cinture.
func metti(x: float) -> void:
	var tt := maxf(x, 0.0)
	var pos: Vector3
	var avanti: Vector3
	var centro := Vector3(22.0, -2.6, 11.0)
	if tt < GALLEGGIA:
		var m := metri(tt)
		if m > _entra:
			m += _salta
		pos = curva.sample_baked(m, true)
		avanti = curva.sample_baked(minf(m + 0.5, curva.get_baked_length()), true) - curva.sample_baked(maxf(m - 0.5, 0.0), true)
		var r := Vector2(pos.x - centro.x, pos.z - centro.z).length()
		var resta := curva.get_baked_length() - m
		if _ridotto and resta < _scivolo:
			# il salto diventa uno scivolo: comincia dall'orlo e scende piano fino in fondo
			var su := curva.sample_baked(curva.get_baked_length() - _scivolo, true).y
			var fondo := curva.sample_baked(curva.get_baked_length(), true).y
			pos.y = lerpf(fondo, su, smoothstep(0.0, 1.0, resta / _scivolo))
		pos.y += (0.0 if _ridotto else 0.05) * sin(tt * 4.1) * smoothstep(0.0, 0.5, tt) - GommoneRapide.PESCA - 0.06 * exp(-r * 0.3)
	else:
		var d: Dictionary = PiantaRapide.dati()["NASTRO"]
		var a := Vector3(d["da"][0], d["da"][1], d["da"][2])
		var b := Vector3(d["a"][0], d["a"][1], d["a"][2])
		var k := smoothstep(0.0, 1.0, (tt - GALLEGGIA - 0.8) / (SU - GALLEGGIA - 1.2)) * 0.5 + clampf((tt - GALLEGGIA - 0.8) / (SU - GALLEGGIA - 1.2), 0.0, 1.0) * 0.5
		pos = a.lerp(b, k)
		avanti = b - a
		for r in _tende:
			r.position = a + (b - a) * fposmod(float(r.get_meta(&"i")) / 36.0 + k, 1.0)
	# nel gorgo il gommone guarda sempre lei; fuori guarda dove va
	var verso := Vector3(avanti.x, 0, avanti.z).normalized()
	var dentro := smoothstep(1.8, 4.4, tt) * (1.0 - smoothstep(SPINTA + 0.3, SPINTA + 1.5, tt))
	var a_lei := Vector3(centro.x - pos.x, 0, centro.z - pos.z).normalized()
	verso = verso.slerp(a_lei, dentro).normalized() if verso.dot(a_lei) > -0.98 else a_lei
	var base := Basis.looking_at(-verso, Vector3.UP)
	if tt >= GALLEGGIA:
		base = base * Basis(Vector3.RIGHT, -atan2(9.5, 22.1) * smoothstep(GALLEGGIA, GALLEGGIA + 1.0, tt) * (1.0 - smoothstep(SU - 1.0, SU, tt)))
	gommone.transform = Transform3D(base, pos)
	# (la notte che entra dal boccaporto non arriva dentro il vulcano, né nel buco del salto e nella galleria del nastro)
	zona.sole.chiuso = maxf(smoothstep(1.5, 3.5, tt) * (1.0 - smoothstep(SPINTA + 0.3, SPINTA + 1.5, tt)), smoothstep(SALTO - 1.8, SALTO - 1.1, tt) * (1.0 - smoothstep(SU - 4.0, SU - 1.0, tt)))
	_luce_uscita.visible = tt > GALLEGGIA
	((_lampada.find_child("globo", true, false) as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = GuscioRapide.GLOBO * float(_luce_uscita.visible)
	_lei(tt, centro)
	_cintura(tt)
	_suoni(tt)


static func _k(x: float, a: float, b: float) -> float:
	return smoothstep(a, b, x)


## Lei: ferma in mezzo, immersa fino al petto, gira su sé stessa con te. Poi si avvicina, e le mani.
func _lei(x: float, centro: Vector3) -> void:
	var si := x > 1.2 and x < SPINTA + 3.2
	zona.lei.mostra(si)
	if not si:
		zona.luce_di_scena(Vector3.ZERO, 0.0, 0.0)
		return
	var o := zona.global_position
	var g := gommone.position
	var via := Vector3(g.x - centro.x, 0, g.z - centro.z).normalized()
	var vicino := _k(x, TOCCA - 1.4, TOCCA + 0.2) * (1.0 - _k(x, SPINTA + 0.1, SPINTA + 1.4))
	var dist := lerpf(0.0, Vector2(g.x - centro.x, g.z - centro.z).length() - 1.72, vicino)
	zona.lei.solo_mano(false)
	if zona.lei.modello.animazione != &"fluttua":
		zona.lei.anima(&"fluttua")
		zona.lei.modello.segui_con_la_testa(1.0, 0.8)
	# il petto sta sempre a filo dell'acqua, un palmo sopra: da lì in giù non si vede
	zona.lei.petto_in(o + centro + via * dist + Vector3.UP * (0.12 + RIALZO * vicino - 0.14 * (1.0 - vicino) - 1.6 * (1.0 - _k(x, 1.2, 3.0))), Basis.looking_at(-via, Vector3.UP))
	zona.luce_di_scena(centro + via * dist, 1.0, 0.0)
	zona.lei.luce.light_color = ColoriLuce.LEI
	# la luce viene da dentro di lei (DECISIONI, legge del corpo): sta nella campana, e da lì scende sulla faccia, sulle spalle e sull'acqua
	zona.lei.luce.global_position = o + centro + via * (dist + 0.06) + Vector3.UP * 0.86
	zona.lei.luce.light_energy = 1.5
	zona.lei.luce.visible = true
	zona.lei.luce.light_specular = 0.15
	var br: BracciaDiLei = zona.lei.braccia
	br.polso_max = 42.0
	var q := x - TOCCA
	var gt := gommone.global_transform
	var fuori := gt.basis * Vector3(0, 0, 1)
	var bordo_l := gt * Vector3(-0.30, 0.872, 1.16)
	var bordo_r := gt * Vector3(0.34, 0.872, 1.16)
	# (a riposo le braccia seguono l'animazione)
	var su := _k(q, -0.7, 0.05) * (1.0 - _k(q, SPINTA - TOCCA + 0.5, SPINTA - TOCCA + 1.3))
	br.peso[&"L"] = su
	br.peso[&"R"] = _k(q, 0.5, 1.1) * (1.0 - _k(q, SPINTA - TOCCA - 0.2, SPINTA - TOCCA + 0.6))
	# (gomiti larghi e bassi finché le mani stanno sul bordo; per arrivare dentro il gommone si alzano, se no l'avambraccio passa nella gomma)
	var su_l := _k(q, 1.85, 2.25) * (1.0 - _k(q, SPINTA - TOCCA + 0.5, SPINTA - TOCCA + 1.1))
	var su_r := _k(q, 0.6, 1.05) * (1.0 - _k(q, 4.5, 5.0))
	br.gomito[&"L"] = (Vector3.DOWN * 0.7 - gt.basis.x * 0.7).lerp(Vector3.UP * GOMITO_SU - gt.basis.x * 0.8, su_l)
	br.gomito[&"R"] = (Vector3.DOWN * 0.7 + gt.basis.x * 0.7).lerp(Vector3.UP * GOMITO_SU + gt.basis.x * 0.8, su_r)
	var fib := gt * fibbia(q)
	var fib2 := gt * fibbia2(q)
	var verso_te := -fuori
	# (lei è di fronte: la sua destra sta dalla parte di +x, che è la tua sinistra, e le braccia non si incrociano) la destra di lei:
	# la cintura del tuo posto; la sinistra: quella accanto
	var pr := bordo_r.lerp(gt * Vector3(0.60, 0.87, 0.66), _k(q, 0.7, 1.1)).lerp(fib, _k(q, 1.1, 1.3))
	pr = pr.lerp(gt * Vector3(0.34, 0.90, 0.95), _k(q, 3.55, 3.85)).lerp(bordo_r, _k(q, 4.5, 4.9))
	pr += Vector3.UP * 0.08 * _k(q, 0.9, 1.15) * (1.0 - _k(q, 1.5, 1.9))      # (scavalca la gomma)
	# quando le due fibbie si toccano: gli avambracci scendono dal bordo in linea con le mani, che convergono appena; sulla fibbia ci
	# arrivano le punte delle dita, i palmi restano più in là, uno per parte
	var ins := _k(q, 2.3, 2.85) * (1.0 - _k(q, 3.55, 3.85))
	pr = pr.lerp(gt * (fibbia(q) + Vector3(0.105, 0.055, 0.135)), ins)
	var dr := (verso_te + Vector3.DOWN * 0.25 - gt.basis.x * 0.3).lerp(verso_te * 0.86 - gt.basis.x * 0.36 + Vector3.DOWN * 0.36, ins)
	br.porta(&"R", pr, dr, (Vector3.DOWN * 0.8 - gt.basis.x * 0.6).lerp(Vector3.DOWN * 0.9 - gt.basis.x * 0.35, ins), 0.12 + (0.5 - 0.30 * ins) * _k(q, 1.0, 1.25) * (1.0 - _k(q, 3.5, 3.7)))
	var pl := bordo_l.lerp(gt * Vector3(-0.62, 0.87, 0.64), _k(q, 1.95, 2.3)).lerp(fib2, _k(q, 2.3, 2.5))
	pl += Vector3.UP * 0.08 * _k(q, 2.05, 2.3) * (1.0 - _k(q, 2.55, 2.85))
	# due colpetti sul ginocchio
	var colpi := sin(clampf((q - 3.95) / 0.7, 0.0, 1.0) * TAU * 1.0)
	pl = pl.lerp(gt * Vector3(-0.28, 0.95 + 0.07 * maxf(colpi, 0.0), 0.90), _k(q, 3.6, 3.95)).lerp(gt * Vector3(0.0, 0.92, 1.20), _k(q, 4.65, 5.0))
	pl += fuori * -0.30 * _k(q, SPINTA - TOCCA, SPINTA - TOCCA + 0.4)
	pl = pl.lerp(gt * (fibbia2(q) + Vector3(-0.105, 0.055, 0.135)), ins)
	var dl := (verso_te + Vector3.DOWN * 0.3 + gt.basis.x * 0.2).lerp(verso_te * 0.86 + gt.basis.x * 0.36 + Vector3.DOWN * 0.36, ins)
	# (i colpetti: di sbieco e un po' più in là, che si vedano le dita)
	dl = dl.lerp(verso_te * 0.62 + gt.basis.x * 0.62 + Vector3.DOWN * 0.22, _k(q, 3.6, 3.95) * (1.0 - _k(q, 4.65, 5.0)))
	br.porta(&"L", pl, dl, (Vector3.DOWN + gt.basis.x * 0.5 * _k(q, 2.0, 2.4) * (1.0 - _k(q, 3.5, 3.8))).lerp(Vector3.DOWN * 0.9 + gt.basis.x * 0.35, ins), maxf(0.12 + (0.5 - 0.30 * ins) * _k(q, 2.1, 2.35) * (1.0 - _k(q, 3.45, 3.65)), 0.42 * (1.0 - _k(q, 1.9, 2.2))))
	if q < 0.5 or q > 4.7:
		br.chiuse[&"L"] = [0.0, 0.55, 0.7, 0.75]


## Dove sta la fibbia della tua cintura (gommone), a [param q] secondi dal tocco: tirata, non arriva; la guarda; poi si incontrano.
func fibbia(q: float) -> Vector3:
	var a := Vector3(0.62, 0.74, 0.62)
	var corta := Vector3(0.20, 0.93, 0.76)
	var insieme := Vector3(0.035, 0.92, 0.74)
	var qui := a.lerp(corta, _k(q, 1.2, 1.7)).lerp(insieme, _k(q, 2.8, 3.05)) + Vector3(0, 0, 0.05) * sin(clampf((q - 3.15) / 0.35, 0.0, 1.0) * PI)
	# (finito, resta in grembo: davanti al petto, sul nastro in salita, arrivava a un palmo dagli occhi)
	return qui.lerp(Vector3(0.035, 0.60, 0.50), _k(q, 5.6, 6.6))


func fibbia2(q: float) -> Vector3:
	var a := Vector3(-0.64, 0.74, 0.60)
	var insieme := Vector3(-0.035, 0.92, 0.74)
	var qui := a.lerp(insieme, _k(q, 2.4, 3.0)) + Vector3(0, 0, 0.05) * sin(clampf((q - 3.15) / 0.35, 0.0, 1.0) * PI)
	# (finito, resta in grembo: davanti al petto, sul nastro in salita, arrivava a un palmo dagli occhi)
	return qui.lerp(Vector3(-0.035, 0.60, 0.50), _k(q, 5.6, 6.6))


func _cintura(x: float) -> void:
	var q := x - TOCCA
	var sciolta := _clic >= 2
	var a := fibbia(q) if not sciolta else Vector3(0.62, 0.45, 0.50)
	var b := fibbia2(q) if not sciolta else Vector3(-0.66, 0.45, 0.42)
	# passano a 12 cm dal petto, nel quarto basso dello schermo
	_striscia(_cinture[0], Vector3(0.66, 0.30, 0.10), a, 0.03 + 0.10 * (1.0 - _k(q, 1.2, 1.7)))
	_striscia(_cinture[1], Vector3(-0.70, 0.30, 0.05), b, 0.03 + 0.10 * (1.0 - _k(q, 2.4, 3.0)))
	# la fibbia: due pezzi di plastica nera che si toccano
	var im := _cinture[2].mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector3 in [a, b]:
		_mattone(im, c, Vector3(0.034, 0.026, 0.011))
	im.surface_end()
	_cinture[2].material_override = zona.guscio._ferro


## Un pezzo di plastica pieno, coi suoi sei lati.
static func _mattone(im: ImmediateMesh, c: Vector3, m: Vector3) -> void:
	for asse in 3:
		for verso: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[asse] = verso
			var u := Vector3.ZERO
			u[(asse + 1) % 3] = m[(asse + 1) % 3]
			var w := Vector3.ZERO
			w[(asse + 2) % 3] = m[(asse + 2) % 3] * -verso
			var o := c + n * m
			for v: Vector3 in [o - u - w, o + u - w, o + u + w, o - u - w, o + u + w, o - u + w]:
				im.surface_set_normal(n)
				im.surface_add_vertex(v)


func _striscia(mi: MeshInstance3D, a: Vector3, b: Vector3, molla: float) -> void:
	var im := mi.mesh as ImmediateMesh
	im.clear_surfaces()
	mi.material_override = _m_cintura
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var d := (b - a).normalized()
	var lato := d.cross(Vector3(0, 0, 1)).normalized() * 0.024
	for i in 13:
		var k := i / 12.0
		var p := a.lerp(b, k) + Vector3.DOWN * molla * sin(k * PI) + Vector3(0, 0, 0.10) * sin(k * PI)
		im.surface_set_normal(Vector3(0, 0.5, 0.86))
		im.surface_add_vertex(p + lato)
		im.surface_add_vertex(p - lato)
	im.surface_end()


func _suoni(x: float) -> void:
	for q in [[0.1, &"tuffo", 0.0, 0.7], [3.0, &"lei_canto_prima_vicino", -6.0, 1.0], [TOCCA, &"gonfiabile_colpito", -4.0, 0.9], [TOCCA + 1.7, &"gonfiabile_colpito", -14.0, 1.6], [TOCCA + 3.05, &"cassaforte_clic_c", 3.0, 1.2], [TOCCA + 4.1, &"gonfiabile_colpito", -9.0, 1.3],
			[TOCCA + 4.35, &"gonfiabile_colpito", -9.0, 1.35], [SPINTA, &"gonfiabile_colpito", 0.0, 0.7], [SPINTA + 1.2, &"tuffo", -2.0, 1.1], [SALTO - 0.05, &"tuffo", 5.0, 0.7], [GALLEGGIA + 0.8, &"catena_tirata", 0.0, 0.9]]:
		if x >= q[0] and x < float(q[0]) + 0.4 and _una(StringName("s%.2f" % q[0])):
			Audio.suona(q[1], gommone, q[2], q[3])
	if x > SPINTA + 0.2 and _una(&"catena"):
		# (dietro la tela qualcuno ha già cominciato a tirarlo su: si sente la catena, di là dalla roccia)
		zona.sole.torna_su(3, 0.6)
	if x > SPINTA + 0.8 and x < GALLEGGIA and _una(&"accesa"):
		# l'attrazione prova a riaccendersi: funziona ancora, quel che ne resta
		zona.festa(true)
	if x > FUORI_DAL_VULCANO and x < GALLEGGIA and _una(&"prova"):
		# e appena si è fuori anche il sole, per un secondo: si vede tutto, e chi c'è
		zona.sole.prova(1.4)
	if x > GALLEGGIA and _una(&"spenta"):
		zona.festa(false)


## La cintura la slacci tu: due clic. Poi si scende sulla terrazza.
func slaccia() -> void:
	if fase != Fase.NASTRO or t < SU:
		return
	_clic += 1
	Audio.suona(&"cassaforte_clic_a", gommone, 2.0, 1.0)
	_cintura(t)
	if _clic < 2:
		return
	_slacci.enabled = false
	seduto = false
	fase = Fase.FATTO
	Regista.copione(&"rapide_notte", false)
	zona.chiudi_scena()
	var p := GameState.player
	_mani(p, false)
	p.set_physics_process(true)
	p.teleport(zona.to_global(Vector3(4.2, 3.75, -9.2)), p.yaw, 0.0)
	slacciato.emit()
	zona.dopo_il_giro()
	_chiudi_il_nastro()


## In cima il gommone resta sul nastro e lo tappa: di lì non si torna giù.
func _chiudi_il_nastro() -> void:
	var b := StaticBody3D.new()
	b.name = "TappoNastro"
	b.collision_layer = Layers.WORLD
	b.set_meta(&"superficie", &"gomma")
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = Vector3(0.6, 2.4, 3.2)
	f.shape = c
	b.add_child(f)
	add_child(b)
	b.position = Vector3(gommone.position.x + 0.9, gommone.position.y + 1.0, -10.05)


## Ripartenze: prima della notte non c'è niente da ricordare; dopo, il giro è fatto e si è sulla terrazza.
func gia_fatto() -> void:
	fase = Fase.FATTO
	t = SU
	_clic = 2
	_notte(40.0)
	metti(SU)
	zona.lei.mostra(false)
	_chiudi_il_nastro()
	gommone.mano_sotto = 0.0
