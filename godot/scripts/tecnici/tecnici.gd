extends Node3D
## Ambienti tecnici del capitolo 1 (tappe 5-6 di docs/livello/capitolo1.md): dal portello sul fondo
## della piscina a onde si scende nella camera delle onde (26 m), poi il tunnel porta alla sala pompe.
## Modelli: assets/ambienti_tecnici/*.gltf (script in tools/blender/ambienti2_*.py).
##
## Qui c'è solo la preparazione visiva e i segnaposto: materiali senza ripetizioni (gli stessi shader
## degli interni), luci segnaposto, decal. La logica di gioco (turbine, leva, porte, paratie, acqua)
## la monta l'integratore partendo dai marker in Marker/ (vedi scenes/tecnici/LEGGIMI.md).
##
## Da sola crea un giocatore in fondo alla scala del pozzo e l'Environment, per provarla e per gli scatti.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const NEON_SCRIPT := preload("res://addons/grafica/neon.gd")
const LUCE_EMERGENZA_SCRIPT := preload("res://addons/grafica/luce_emergenza.gd")
const PARETE := preload("res://shaders/interni/parete.gdshader")
const PIASTRELLE := preload("res://shaders/interni/piastrelle.gdshader")
const SHT := "res://assets/ambienti_interni/shader_tex/"
const TEXI := "res://assets/ambienti_interni/texture/"

## Vero quando la scena gira da sola: crea giocatore ed Environment.
@export var giocatore_proprio := true

## materiale importato -> come trattarlo
const PARETI_BASE := {
	# soglia_alto: la ruggine sopra la quota dei tubi, circa un terzo di prima; scrostatura delle lamiere dimezzata
	# (muri più calmi, proposta texture_muri del 23 ottobre: prima 0,35 e 0,15)
	"cemento": {"tinta": Color(0.95, 0.95, 0.95), "scrostatura": 0.0, "soglia_alto": 0.62},
	"cemento_bagnato": {"tinta": Color(0.9, 0.9, 0.9), "scrostatura": 0.0, "soglia_alto": 0.62},
	"lamiere_rivettate": {"tinta": Color(1, 1, 1), "scrostatura": 0.07, "soglia_alto": 0.62},
}
const PIASTRELLE_BASE := {
	"piastrelle_muro": {"per_lato": 0.0, "bagnato": 0.15},
	"pavimento_bagnato": {"per_lato": 0.0, "bagnato": 0.55},
}
const TINTE_TURBINE := {"TURBINA_1": Color(1.35, 1.05, 0.25), "TURBINA_2": Color(1.4, 0.35, 0.3), "TURBINA_3": Color(0.35, 0.6, 1.5)}

## Il raccordo (corridoio, scale, magazzino) col suo arredo si carica a richiesta (RaccordoARichiesta), non con la sala.
## Falso: c'è dall'inizio, com'era fino alla 0.6.1.
@export var raccordo_a_richiesta := true

## Le insegne attorno alle pompe, il cavedio e la fila degli stivaletti (CuorePompe).
@export var cuore_della_nave := true
## I manicotti di vetro sui tubi del raccordo, col rosa che accompagna il giocatore (Vene).
@export var vene_nel_raccordo := true

@onready var ambienti: Node3D = $Ambienti

var cuore: CuorePompe
## Qualcosa di pesante sulla griglia del cavedio (PassiSullaGriglia): il momento lo sceglie il regista, o da solo.
var passi: PassiSullaGriglia

## Chi carica e tiene il raccordo.
var raccordo_richiesta: RaccordoARichiesta

static var _cache := {}


## Mesh dei modelli senza la loro scatola di collisione (*-convcolonly) nel generatore: si attraversavano
## camminando (controllo di posizionamento del 22 ottobre). Prendono la collisione della loro forma.
## (SALA_ringhiera no: ha le sue scatole nel generatore, e i montanti della scaletta della vasca, che sono nella
## stessa mesh, vanno lasciati liberi: si esce dalla vasca passandoci in mezzo.)
const SENZA_COLLISIONE := ["QUADRO_elettrico", "QUADRO_strumenti", "SALA_arredo", "SALA_tubi",
		"CAMERA_pozzo", "CAMERA_bocchette"]


func _ready() -> void:
	# le cose delle altre squadre, a zona pronta (innesti/LEGGIMI.md)
	Innesti.monta_dopo(self, &"tecnici")
	# (un pezzo per fotogramma quando si entra dalla schermata di caricamento, se no tutti adesso: CodaSala)
	for pezzo: Callable in [_soffitto_e_materiali, _cuore, _passi, _collisioni_mancanti, _chiudi_fessura_onde, _fogli, _prepara_acqua, _prepara_luci.bind(ambienti),
			_decal, _forme, _raccordo_a_richiesta]:
		CodaSala.fai(self, pezzo)


func _soffitto_e_materiali() -> void:
	if cuore_della_nave:
		CuorePompe.buca_soffitto(ambienti.get_node(^"SalaPompe") as Node3D)
	_applica_materiali(ambienti)


func _cuore() -> void:
	if cuore_della_nave:
		cuore = CuorePompe.new()
		cuore.name = "CuorePompe"
		add_child(cuore)
		cuore.costruisci(ambienti.get_node(^"SalaPompe") as Node3D)


func _passi() -> void:
	if cuore_della_nave:
		passi = PassiSullaGriglia.new()
		passi.name = "PassiSullaGriglia"
		add_child(passi)


func _raccordo_a_richiesta() -> void:
	raccordo_richiesta = RaccordoARichiesta.new()
	raccordo_richiesta.name = "RaccordoARichiesta"
	raccordo_richiesta.a_richiesta = raccordo_a_richiesta and not giocatore_proprio
	add_child(raccordo_richiesta)
	if giocatore_proprio:
		_crea_ambiente()
		_crea_giocatore()


func _collisioni_mancanti() -> void:
	for nome in SENZA_COLLISIONE:
		var mi := ambienti.find_child(nome, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			push_warning("Tecnici: %s non c'è, niente collisione da aggiungere" % nome)
			continue
		# un StaticBody3D figlio, sullo strato 1 (Layers.WORLD); la forma la prepara AnticipoSala durante la schermata
		var corpo := StaticBody3D.new()
		corpo.name = nome + "_col"
		var forma := CollisionShape3D.new()
		forma.shape = FormeTenute.leggera(nome, mi.mesh)
		corpo.add_child(forma)
		mi.add_child(corpo)


## La giunzione fra la camera delle onde e la sala pompe: i due modelli lasciavano nel pavimento una fessura di 31 cm
## (z da 25,35 a 25,66) per tutta la larghezza, da cui guardando in basso si vedeva il cielo dell'ambiente (controllo
## del cielo, tests/controllo_cielo.gd, 6 novembre). La chiude una lastra dello stesso cemento della camera, 1 mm sotto
## il pavimento (che la copre ai due bordi), con la sua collisione; e i due lati, dietro i muri.
func _chiudi_fessura_onde() -> void:
	var camera := ambienti.find_child("CAMERA_struttura", true, false) as MeshInstance3D
	if camera == null:
		push_warning("Tecnici: CAMERA_struttura non c'è, la fessura verso la sala pompe resta")
		return
	var lastra := MeshInstance3D.new()
	lastra.name = "pavimento_giunzione_onde"
	var box := BoxMesh.new()
	box.size = Vector3(4.6, 0.3, 0.37)
	lastra.mesh = box
	lastra.material_override = camera.get_active_material(0)
	camera.get_parent().add_child(lastra)
	# (le misure sono del mondo: Tecnici è girato di 90 gradi)
	lastra.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, -9.051 - 0.15, 25.505))
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box.size
	forma.shape = bs
	corpo.add_child(forma)
	lastra.add_child(corpo)
	# i due lati: fra il muro di fondo della camera (z 25,35) e i muri del corridoio verso la sala pompe (z 25,66, x ±1,3)
	# i modelli lasciano la stessa fessura anche di lato, da x ±1,3 a ±2,5 e dal pavimento al soffitto del corridoio
	# (-6,25): si vedeva solo dal vuoto fuori dal corridoio (ricontrollo del collaudo, 6 novembre), ma la si chiude lo
	# stesso. Due lastre di cemento dentro la fessura (z da 25,37 a 25,69: 2 cm dietro il muro della camera, niente facce
	# sovrapposte), da 2 cm oltre la faccia del corridoio: dalla strada stanno dietro i
	# muri e non si vedono.
	for lato in [-1.0, 1.0]:
		var fianco := MeshInstance3D.new()
		fianco.name = "muro_giunzione_onde_%s" % ("ovest" if lato < 0 else "est")
		var fb := BoxMesh.new()
		fb.size = Vector3(1.18, 3.1, 0.32)
		fianco.mesh = fb
		fianco.material_override = camera.get_active_material(2)
		camera.get_parent().add_child(fianco)
		fianco.global_transform = Transform3D(Basis.IDENTITY, Vector3(lato * (1.32 + 0.59), -9.35 + 1.55, 25.53))


# --- Materiali --------------------------------------------------------------------------------

## Le quote dei pavimenti (locali): da lì parete.gdshader misura zoccolo, colature e ruggine dei tubi. Il raccordo è una
## mesh sola su quattro piani: R1, il pianerottolo L1, T col tratto basso di C2, C2 e C3 col magazzino.
const PIANO := Vector4(0.0, 0.0, 0.0, 0.0)
const PIANI_RACCORDO := Vector4(0.0, 3.625, 7.25, 9.05)
## La maschera delle pozze di camera delle onde e sala pompe (assets_src/tecnici/genera_pozze.py) e il suo rettangolo nel
## mondo (x, z, larghezza x, larghezza z).
const POZZE := "res://assets/ambienti_tecnici/texture/pozze_tecnici.png"
## Il colore del pavimento senza le finte pozze dipinte (assets_src/tecnici/pulisci_pavimento.py).
const PAVIMENTO := "res://assets/ambienti_tecnici/texture/pavimento_pulito_Color.jpg"
const RETTANGOLO_POZZE := Vector4(-4.5, 0.86, 13.0, 47.0)


func _applica_materiali(radice: Node) -> void:
	var rumore: Texture2D = load(SHT + "rumore.png")
	var quota := global_position.y * Vector4.ONE
	for mi in radice.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		var alti := String(m3.name).begins_with("RACCORDO") or String(radice.name) == "SerrandaMagazzino"
		m3.set_instance_shader_parameter(&"piani", (PIANI_RACCORDO if alti else PIANO) + quota)
		for i in m3.mesh.get_surface_count():
			var m := m3.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			var nome := m.resource_name
			var nuovo: Material = null
			if _cache.has(nome):
				nuovo = _cache[nome]
			elif PARETI_BASE.has(nome):
				var d: Dictionary = PARETI_BASE[nome]
				var sm := ShaderMaterial.new()
				sm.shader = PARETE
				sm.set_shader_parameter("usa_base", true)
				sm.set_shader_parameter("pannelli", false)
				sm.set_shader_parameter("colore_vernice", d["tinta"])
				sm.set_shader_parameter("base_albedo", m.albedo_texture)
				sm.set_shader_parameter("base_normal", m.normal_texture)
				sm.set_shader_parameter("base_rough", m.roughness_texture)
				# variante "scrostata": ruggine degli interni (solo dove serve)
				sm.set_shader_parameter("scrostatura", d["scrostatura"])
				sm.set_shader_parameter("soglia_alto", d["soglia_alto"])
				sm.set_shader_parameter("scrostata_albedo", load(TEXI + "ruggine_col.jpg"))
				sm.set_shader_parameter("scrostata_normal", load(TEXI + "ruggine_nrm.jpg"))
				sm.set_shader_parameter("scrostata_rough", load(TEXI + "ruggine_met-ruggine_rgh.jpg"))
				sm.set_shader_parameter("lamiera_normal", load(SHT + "lamiera_nrm.jpg"))
				sm.set_shader_parameter("colature", load(SHT + "colature.png"))
				sm.set_shader_parameter("rumore", rumore)
				sm.set_shader_parameter("quota_tubi", 3.2)
				nuovo = sm
			elif PIASTRELLE_BASE.has(nome):
				var d: Dictionary = PIASTRELLE_BASE[nome]
				var sm := ShaderMaterial.new()
				sm.shader = PIASTRELLE
				sm.set_shader_parameter("albedo_tex", m.albedo_texture)
				sm.set_shader_parameter("normal_tex", m.normal_texture)
				sm.set_shader_parameter("rough_tex", m.roughness_texture)
				sm.set_shader_parameter("rumore", rumore)
				sm.set_shader_parameter("piastrelle_per_lato", d["per_lato"])
				sm.set_shader_parameter("bagnato", d["bagnato"])
				sm.set_shader_parameter("profondita_fughe", 0.0)
				if nome == "pavimento_bagnato":
					sm.set_shader_parameter("albedo_tex", load(PAVIMENTO))
					sm.set_shader_parameter("chiazze_rumore", 0.0)
					sm.set_shader_parameter("sporco", 0.12)
					sm.set_shader_parameter("maschera_pozze", load(POZZE))
					sm.set_shader_parameter("rettangolo_pozze", RETTANGOLO_POZZE)
				nuovo = sm
			elif nome == "lamiera_forata":
				# La canaletta della camera delle onde (riscontro della v0.3.1, punto 5): è una scatola
				# sottile col fondo alla quota del pavimento. Con la trasparenza "blend" e le due facce, dai
				# fori si vedevano due superfici alla stessa quota che sfarfallavano a cerchietti. Fori ritagliati
				# (alpha scissor) e solo le facce davanti: dai fori si vede il pavimento, fermo.
				var lam := m.duplicate() as BaseMaterial3D
				lam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				lam.alpha_scissor_threshold = 0.5
				lam.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
				lam.cull_mode = BaseMaterial3D.CULL_BACK
				nuovo = lam
			elif nome == "carta_sporca":
				# I fogli del glTF della sala pompe sono scatole piatte senza texture: sulla scrivania
				# sembravano una forma grigia e di lato spuntavano dietro il monitor (riscontro della
				# v0.3.7). Spariscono: al loro posto i fogli veri del kit di dettagli (_fogli).
				var via := StandardMaterial3D.new()
				via.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				via.albedo_color = Color(0, 0, 0, 0)
				via.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				nuovo = via
			elif m.albedo_texture and m.albedo_texture.resource_path.contains("Rust004"):
				# la ruggine calma più grande (proposta texture_muri del 23 ottobre: più fitta, le macchie si notavano)
				var rug := m.duplicate() as BaseMaterial3D
				rug.uv1_scale = m.uv1_scale * 0.7
				nuovo = rug
			elif nome.begins_with("ACQUA"):
				var acqua := StandardMaterial3D.new()
				acqua.albedo_color = Color(0.02, 0.025, 0.025, 0.85)
				acqua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				acqua.roughness = 0.03
				acqua.metallic_specular = 0.8
				nuovo = acqua
			_cache[nome] = nuovo
			if nuovo:
				m3.set_surface_override_material(i, nuovo)
	# turbine colorate (la girante Meshy è d'acciaio: la tinta dice l'ordine dello schema)
	for nome in TINTE_TURBINE:
		var t := radice.find_child(nome, true, false) as MeshInstance3D
		if t and t.mesh:
			var b := t.mesh.surface_get_material(0) as BaseMaterial3D
			if b:
				var c := b.duplicate() as BaseMaterial3D
				c.albedo_color = TINTE_TURBINE[nome]
				t.material_override = c
	# neon spenti: il diffusore non brilla
	var spento := StandardMaterial3D.new()
	spento.albedo_color = Color(0.62, 0.64, 0.62)
	spento.roughness = 0.35
	for n in radice.find_children("*_tubi", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = spento
	for n in radice.find_children("*_vetro_spento", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = spento


# --- Fogli sulla scrivania e per terra (kit di dettagli) -------------------------------------------

## [nodo del kit, posizione nella sala pompe (coordinate del glTF), rotazione in gradi, scala]: due
## fogli e un appunto sul piano della scrivania, accanto al monitor; tre carte per terra.
## (24 dicembre: i due fogli hanno fatto posto alla lampada della scrivania, LuciBuio: uno davanti, uno caduto per terra)
const FOGLI := [
	["det_foglio_1", Vector3(5.0, 0.781, 5.22), 82.0, 0.8],
	["det_foglio_3", Vector3(3.55, 0.004, 4.85), -28.0, 0.7],
	["det_carta_accartocciata_2", Vector3(4.82, 0.78, 5.62), 0.0, 1.0],
	["det_foglio_2", Vector3(-1.5, 0.004, 0.4), 30.0, 1.0],
	["det_foglio_4", Vector3(1.1, 0.004, -0.4), -10.0, 1.0],
	["det_carta_accartocciata_1", Vector3(-4.2, 0.0, 3.6), 0.0, 1.0],
]


func _fogli() -> void:
	var sala := ambienti.get_node_or_null(^"SalaPompe") as Node3D
	if sala == null or not ResourceLoader.exists("res://assets/ambiente/dettagli/gltf/detriti.gltf"):
		return
	var kit: Node3D = (load("res://assets/ambiente/dettagli/gltf/detriti.gltf") as PackedScene).instantiate()
	for f in FOGLI:
		var n := kit.find_child(f[0], true, false) as Node3D
		if n == null:
			continue
		var copia := n.duplicate() as Node3D
		copia.name = "Foglio_" + String(f[0])
		# nel GLB del kit i nodi sono messi in fila: conta solo l'origine (alla base del foglio)
		copia.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(f[2])).scaled(Vector3.ONE * f[3]), f[1])
		sala.add_child(copia)
	kit.free()


# --- Acqua nera della vasca di raccolta (la disegna l'addon acqua: Acqua/AcquaVascaRaccolta) -----

func _prepara_acqua() -> void:
	var segnaposto := ambienti.find_child("ACQUA_vasca_raccolta", true, false) as Node3D
	if segnaposto:
		segnaposto.visible = false
	# scatola della sala pompe per i riflessi dell'acqua, in coordinate mondo (la scena nel livello è girata)
	var link := get_node_or_null("Acqua/AcquaVascaRaccolta")
	if link == null:
		return
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for i in 8:
		var p := global_transform * Vector3(46.3 if i & 1 else 28.3, 5.5 if i & 2 else -1.7, 3.8 if i & 4 else -8.2)
		lo = lo.min(p)
		hi = hi.max(p)
	link.set(&"env_box_min", lo)
	link.set(&"env_box_max", hi)
	if link.has_method(&"_apply_style"):
		link.call(&"_apply_style")


# --- Luci segnaposto (le finali le fa la sessione grafica) ------------------------------------

## Il raccordo arriva dopo (RaccordoARichiesta): gli stessi materiali, luci e decal del resto.
func prepara_raccordo(racc: Node3D) -> void:
	# il tubo piccolo di C2 passava dentro il vetro di questa lampada: sta 35 cm più in basso, sullo stesso muro
	for nome in ["lampada_t7_c2c", "lampada_t7_c2c_vetro", "LUCE_rossa_t7_c2c"]:
		var l := racc.get_node_or_null(nome) as Node3D
		if l:
			l.position.y -= 0.35
	# sul pianerottolo T si apre la porta d'uscita delle rapide: la lampada che ci stava sopra sale di 45 cm
	for nome in ["lampada_rc3", "lampada_rc3_vetro", "LUCE_rossa_rc3"]:
		var l := racc.get_node_or_null(nome) as Node3D
		if l:
			l.position.y += 0.45
	_applica_materiali(racc)
	_prepara_luci(racc)
	_decal_raccordo(racc)


## Quante rosse sono già passate (l'alternanza di ombre e sfarfallii continua nel raccordo).
var _rosse := 0


func _prepara_luci(radice: Node) -> void:
	for tubo in radice.find_children("*_tubo_sfarfalla", "MeshInstance3D", true, false):
		var neon: Node3D = NEON_SCRIPT.new()
		neon.name = String(tubo.name).replace("_tubo_sfarfalla", "_neon")
		neon.set(&"modalita", 1)
		neon.set(&"colore", Color(0.6, 0.95, 1.0))
		# Il Neon va montato completo (tubo del modello + luce) PRIMA di entrare nella scena,
		# come negli interni: se entra vuoto si costruisce da solo un'altra plafoniera con
		# un'altra luce (neon doppi) e non vede la luce aggiunta dopo.
		var genitore := tubo.get_parent()
		neon.transform = (tubo as Node3D).transform
		genitore.remove_child(tubo)
		neon.add_child(tubo)
		(tubo as Node3D).transform = Transform3D.IDENTITY
		var luce := OmniLight3D.new()
		luce.light_color = Color(0.6, 0.95, 1.0)
		luce.light_energy = 1.2
		luce.omni_range = 7.0
		luce.shadow_enabled = true
		luce.position = Vector3(0, -0.2, 0)
		neon.add_child(luce)
		genitore.add_child(neon)
	for l in radice.find_children("LUCE_rossa_*", "Light3D", true, false):
		var le: Node3D = LUCE_EMERGENZA_SCRIPT.new()
		le.name = String(l.name).replace("LUCE_rossa_", "emergenza_")
		le.set(&"modalita", 1 if _rosse % 3 == 2 else 0)
		le.set(&"energia", 2.0)
		le.set(&"portata", 8.0)
		le.set(&"energia_nebbia", 0.4)
		le.set(&"ombre", _rosse % 2 == 0)
		l.get_parent().add_child(le)
		le.global_position = l.global_position
		l.visible = false
		CodaSala.dopo(self, _nascondi_lampada_addon.bind(le))
		_rosse += 1
	for l in radice.find_children("LUCE_*", "Light3D", true, false):
		if l.visible and not String(l.name).begins_with("LUCE_rossa_"):
			l.light_energy = minf(l.light_energy, 2.0)
			if l is OmniLight3D:
				(l as OmniLight3D).omni_range = 6.0
			l.shadow_enabled = true


func _nascondi_lampada_addon(le: Node) -> void:
	# la lampada c'è già nel modello: quella dell'addon si toglie (nascosta restava un doppione per il controllo
	# di posizionamento); il suo materiale, che pulsa, lo tiene l'addon
	for m in le.find_children("*", "MeshInstance3D", false, false):
		m.queue_free()


# --- Decal: macchie, colature di ruggine e crepe in punti scelti ------------------------------

func _decal() -> void:
	var camera: Node3D = $Ambienti/CameraOnde
	var sala: Node3D = $Ambienti/SalaPompe
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	MaterialiInterni.ruggine_contate = 0
	# camera delle onde: colature sul muro sud (z = 2,2) e sul soffitto, macchie a terra
	for x in [1.5, 4.8, 8.2, 11.7, 15.3, 19.6, 22.6]:
		MaterialiInterni.decal(camera, "ruggine", Vector3(x + rng.randf_range(-0.4, 0.4), 2.9, 2.18), Vector3(0, 0, -1), 0.7, 1.6, 0.8)
	for x in [3.0, 9.0, 13.0, 20.0]:
		MaterialiInterni.decal(camera, "macchia", Vector3(x, 4.18, rng.randf_range(-1.2, 1.2)), Vector3.DOWN, 1.8, 1.8, 0.75, rng.randf_range(0, TAU))
		MaterialiInterni.decal(camera, "macchia", Vector3(x + 1.3, 0.0, rng.randf_range(-1.4, 1.4)), Vector3.UP, 1.5, 1.5, 0.6, rng.randf_range(0, TAU))
	for x in [2.4, 12.6, 22.0]:
		MaterialiInterni.decal(camera, "crepa", Vector3(x, 0.6, 2.18), Vector3(0, 0, -1), 1.0, 1.0, 0.9, rng.randf_range(0, TAU))
	# sala pompe: colature sotto il collettore (muro nord, z = -6 nel glTF) e sopra la vasca
	for x in [-7.0, -3.5, 0.5, 4.0, 7.5]:
		MaterialiInterni.decal(sala, "ruggine", Vector3(x, 3.6, -5.98), Vector3(0, 0, 1), 0.8, 1.8, 0.8)
	for p in [Vector3(-4.4, 5.48, 0.6), Vector3(4.0, 5.48, -2.0), Vector3(-6.0, 5.48, 3.5)]:
		MaterialiInterni.decal(sala, "macchia", p, Vector3.DOWN, 2.2, 2.2, 0.7, rng.randf_range(0, TAU))
	# (a terra niente macchie: sul pavimento pulito sembravano ombre senza padrone; ci sono le pozze vere)
	MaterialiInterni.decal(sala, "crepa", Vector3(-8.98, 0.7, 4.0), Vector3(1, 0, 0), 1.0, 1.0, 0.9, 1.0)


## Il raccordo: colature sul muro sud del corridoio, macchie a terra e sul pianerottolo in cima.
func _decal_raccordo(racc: Node3D) -> void:
	for x in [47.4, 49.9]:
		MaterialiInterni.decal(racc, "ruggine", Vector3(x, 1.9, 2.38), Vector3(0, 0, -1), 0.6, 1.4, 0.8)
	MaterialiInterni.decal(racc, "macchia", Vector3(48.2, 0.0, 1.4), Vector3.UP, 1.4, 1.4, 0.6, 0.7)
	MaterialiInterni.decal(racc, "macchia", Vector3(44.5, 7.25, -7.8), Vector3.UP, 1.4, 1.4, 0.6, 2.1)
	MaterialiInterni.decal(racc, "crepa", Vector3(52.58, 1.0, -1.0), Vector3(-1, 0, 0), 1.0, 1.0, 0.9, 0.4)


# --- Forme sui colori (build 0.6.0, opzione «Forme sui colori», FormeColori) ------------------------

## Le turbine della sala pompe (coordinate del glTF): x della forma e il suo colore (TURBINA_1 gialla, TURBINA_2 rossa,
## TURBINA_3 blu). La forma sta sul fronte del basamento di cemento, sotto la turbina: il fronte è il piano z = -1,1, alto
## 30 cm (la turbina, 5 cm davanti, comincia a 45 cm da terra), così la forma è larga 28 cm. Sotto la gialla sta 55 cm a
## sinistra del centro (x -6,05; la turbina va da -6,25 a -4,75): al centro il tubo di gomma che sale sul basamento a
## x -5,3, 16 cm davanti, ne copriva un bordo a chi arriva dalla stanza (ritocco del coordinatore del 17 dicembre;
## misurata dalla strada, dall'ingresso del tunnel fino alla pompa rossa, si vede tutta da ogni punto).
## (24 dicembre: anche quella blu a sinistra, x 2,9: al centro la copre il fondo dell'insegna a goccia)
const FORME_TURBINE := [[-6.05, "giallo"], [-1.0, "rosso"], [2.9, "blu"]]
const FORMA_TURBINA_MISURA := 0.28
## Nello schema delle pompe sul muro est (uv della texture schema_pompe_Color.jpg, assets_src: ambienti2_texture_derivate.py):
## sotto ogni pompa disegnata, nella fascia libera fra i puntini dell'ordine e la cornice. Da sinistra blu, giallo, rosso.
const FORME_SCHEMA := [[Vector2(0.1855, 0.86), "blu"], [Vector2(0.5, 0.86), "giallo"], [Vector2(0.8145, 0.86), "rosso"]]
const FORMA_SCHEMA_MISURA := 0.22


func _forme() -> void:
	var sala := ambienti.get_node_or_null(^"SalaPompe") as Node3D
	if sala == null:
		return
	for f in FORME_TURBINE:
		# il fronte del basamento guarda verso +Z (verso chi colpisce la turbina)
		FormeColori.metti(sala, Transform3D(FormeColori.girata(Vector3.BACK), Vector3(f[0], 0.15, -1.1)), f[1],
				FORMA_TURBINA_MISURA, 0.06)
	var schema := sala.find_child("SCHEMA_pompe", true, false) as MeshInstance3D
	if schema:
		for f in FORME_SCHEMA:
			FormeColori.metti_su_uv(schema, f[0], f[1], FORMA_SCHEMA_MISURA)


# --- Da sola: Environment e giocatore ---------------------------------------------------------

func _crea_ambiente() -> void:
	var we := WorldEnvironment.new()
	var env: Environment = AmbienteHorror.crea(false)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.6, 0.7)
	env.ambient_light_energy = 0.12
	env.tonemap_exposure = 0.9
	we.environment = env
	add_child(we)


func _crea_giocatore() -> void:
	if GameState.player and is_instance_valid(GameState.player):
		return
	var p: Player = PLAYER_SCENE.instantiate()
	p.name = "Player"
	var inizio := get_node_or_null("Marker/marker_arrivo_scala") as Node3D
	p.transform = inizio.global_transform if inizio else Transform3D.IDENTITY
	add_child(p)
