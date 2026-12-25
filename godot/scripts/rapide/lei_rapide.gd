class_name LeiRapide
extends Node3D
## Lei nelle scene delle rapide (la riga del sale, il traghetto, il fenicottero, il giro): il modello di sempre, con le braccia
## che toccano quello che devono toccare. Finché si vede sta nel gruppo LEI_IN_SCENA: nessuno specchio la chiama intanto.

## Dal palmo (il punto che le braccia portano) alla punta delle dita distese (m).
const PALMO_PUNTA := 0.14
const SPALLA := Vector3(-0.27, 3.33, -0.02)      # la spalla destra a riposo, dal nodo del modello

var modello: MedusaAffacciata
var braccia: BracciaDiLei
var luce: OmniLight3D
var _sk: Skeleton3D


func _ready() -> void:
	modello = MedusaAffacciata.new()
	modello.model = LeiOblo.MODELLO
	modello.bell_material = LeiOblo.CAMPANA
	modello.material_map = LeiOblo.MATERIALI.duplicate()
	modello.animazioni_inseguimento = true
	modello.animazione = &"fluttua"
	add_child(modello)
	luce = OmniLight3D.new()
	luce.name = "jilly_luce_rapide"
	luce.light_color = ColoriLuce.LEI
	luce.omni_range = 5.0
	luce.light_energy = 0.0
	luce.light_volumetric_fog_energy = 1.5
	luce.set_meta(&"risveglio_ignora", true)
	add_child(luce)
	_sk = modello.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	braccia = BracciaDiLei.new()
	braccia.name = "Braccia"
	_sk.add_child(braccia)
	mostra(false)


func mostra(si: bool) -> void:
	modello.visible = si
	luce.visible = si
	if si:
		add_to_group(AcquaDiLei.LEI_IN_SCENA)
		# (il gruppo guarda se il nodo si vede: è questo)
		visible = true
	elif is_in_group(AcquaDiLei.LEI_IN_SCENA):
		remove_from_group(AcquaDiLei.LEI_IN_SCENA)


## Tutto il corpo sotto l'acqua, coricato, con la spalla destra in [param spalla] (mondo) e la testa dalla parte opposta a
## [param verso] (dove tende il braccio): fuori si vede solo il braccio.
func corica(spalla: Vector3, verso: Vector3, quanto := 72.0) -> void:
	var d := Vector3(verso.x, 0, verso.z).normalized()
	# il petto guarda in su e verso la riva, la testa va indietro e in giù
	var b := Basis.looking_at(-d, Vector3.UP).rotated(d.cross(Vector3.UP).normalized(), deg_to_rad(quanto))
	# (la spalla vera, com'è nell'animazione di adesso: le braccia la misurano a ogni fotogramma)
	var s := SPALLA
	if braccia.spalla != Vector3.ZERO:
		s = modello.global_transform.affine_inverse() * (_sk.global_transform * braccia.spalla)
	modello.global_transform = Transform3D(b, spalla - b * s)


## Fuori dall'acqua si deve vedere solo il braccio: la testa con la campana si raccoglie sotto le spalle, i nastri si spengono.
func solo_mano(si: bool) -> void:
	braccia.senza_testa = si
	for m in modello.find_children("*", "MeshInstance3D", true, false):
		if String(m.name) not in ["Medusa", "Medusa_Mani"]:
			(m as MeshInstance3D).visible = not si


func anima(nome: StringName, da := -1.0) -> void:
	modello.animazione = nome
	var ap := modello.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(nome):
		ap.play(nome)
		if da >= 0.0:
			ap.seek(da, true)


## Una mano sola fuori dall'acqua. Punto, dita, palmo nel mondo; [param pelo] la quota dell'acqua.
func mano(punto: Vector3, dita: Vector3, palmo: Vector3, dal_largo: Vector3, pelo: float, chiuse := 0.12) -> void:
	var via := Vector3(dal_largo.x, 0, dal_largo.z).normalized()
	var spalla := punto - via * 0.36
	spalla.y = minf(pelo - 0.60, punto.y - 0.50)
	if spalla.distance_to(punto) > 1.22:
		spalla = punto + (spalla - punto).normalized() * 1.22
	solo_mano(true)
	corica(spalla, via, 18.0)
	# l'altra mano resta sotto, lungo il corpo
	braccia.porta(&"L", spalla + Vector3.DOWN * 1.1 - via * 0.35, Vector3.DOWN, via, 0.3)
	braccia.peso[&"L"] = 1.0
	braccia.gomito[&"R"] = Vector3.DOWN * 0.5 - via * 0.6 + via.cross(Vector3.UP) * 0.5
	braccia.porta(&"R", punto, dita, palmo, chiuse)
	braccia.peso[&"R"] = 1.0


## Il braccio che scavalca l'orlo di uno scoglio: la spalla sta più al largo e appena sotto il pelo, il gomito in alto.
func mano_tesa(punto: Vector3, dita: Vector3, palmo: Vector3, dal_largo: Vector3, pelo: float, chiuse := 0.12) -> void:
	var via := Vector3(dal_largo.x, 0, dal_largo.z).normalized()
	var spalla := punto - via * 0.74
	spalla.y = pelo - 0.52
	# (se non ci arriva si avvicina di lato, mai in su: fuori dall'acqua c'è solo il braccio)
	var lato := sqrt(maxf(1.22 * 1.22 - pow(punto.y - spalla.y, 2.0), 0.04))
	if lato < 0.74:
		spalla = Vector3(punto.x - via.x * lato, spalla.y, punto.z - via.z * lato)
	solo_mano(true)
	corica(spalla, via, 18.0)
	braccia.porta(&"L", spalla + Vector3.DOWN * 1.1 - via * 0.35, Vector3.DOWN, via, 0.3)
	braccia.peso[&"L"] = 1.0
	braccia.gomito[&"R"] = Vector3.UP * 0.9 - via * 0.2
	braccia.porta(&"R", punto, dita, palmo, chiuse)
	braccia.peso[&"R"] = 1.0


## La luce sulla mano: sta appena sopra il pelo, dalla parte di chi guarda, così la pelle è bianca e la roccia si accende sotto.
func illumina(punto: Vector3, da: Vector3, energia: float) -> void:
	luce.global_position = punto + da * 0.8 + Vector3.UP * 0.55
	luce.light_energy = energia * 2.2
	luce.light_color = Color(1.0, 0.80, 0.84)
	luce.visible = energia > 0.01


## Il braccio dritto fuori dall'acqua in [param base] (sul pelo), la mano piegata in avanti: il sesto fenicottero.
func fenicottero(testa: Vector3, dita: Vector3, palmo: Vector3, via: Vector3, base: Vector3, chiuse: float) -> void:
	solo_mano(true)
	var spalla := base + Vector3.DOWN * 0.42 - via * 0.05
	corica(spalla, via, 12.0)
	braccia.porta(&"L", spalla + Vector3.DOWN * 1.1 - via * 0.35, Vector3.DOWN, via, 0.3)
	braccia.peso[&"L"] = 1.0
	braccia.gomito[&"R"] = -via
	braccia.porta(&"R", testa, dita, palmo, chiuse)
	braccia.peso[&"R"] = 1.0


## Tutta lei col petto in [param punto] (mondo), girata come [param base], qualunque sia l'animazione.
func petto_in(punto: Vector3, base: Basis) -> void:
	var s := Vector3(0.0, 3.17, 0.05)
	if braccia.petto != Vector3.ZERO:
		s = modello.global_transform.affine_inverse() * (_sk.global_transform * braccia.petto)
	modello.global_transform = Transform3D(base, punto - base * s)
