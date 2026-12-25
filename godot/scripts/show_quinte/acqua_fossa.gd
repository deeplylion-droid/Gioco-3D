class_name AcquaFossa
extends AcquaDiLei
## Lei nella fossa dell'orchestra: la regola è quella di sempre (AcquaDiLei), cambia solo la luce. Qui il suo corpo non si
## deve ancora vedere: esce in controluce, la sua lampada le sta dietro, bassa, sul pelo dell'acqua. Una sagoma nera
## orlata di rosa.

const LUCE_DIETRO := 3.2
## Quanto si spegne la campana (1: resta solo quello che c'è dietro). Un filo di luce sul bordo serve alla sagoma.
const CAMPANA_SCURA := 0.86

## La scena della presa: sul telo, in ombra ([PresaInOmbra]). Senza, quella di sempre.
var scena: PresaInOmbra
var _e_spenta := false


func _init() -> void:
	# (qui non ti sente e non ti vede: guarda il telo. A tradirti è solo la tua ombra che manca)
	usa_senso = false


func _esci() -> void:
	super()
	if _lei and _luce and _luce.get_parent() == _lei:
		_luce.position = Vector3(0.0, 1.15, -1.5)
		_luce.light_energy = LUCE_DIETRO
		_luce.omni_range = 6.5
		_spenta(true)


## Finché è fuori da questa fossa il suo corpo non fa luce: né la campana, né le crepe, né l'anello dell'occhio. Lei è una
## sola per tutto il gioco, quindi appena torna sotto le si ridà tutto.
func _spenta(si: bool) -> void:
	if si == _e_spenta or _lei == null or not is_instance_valid(_lei):
		return
	_e_spenta = si
	# i canali della campana hanno una luce loro, che CorpoLei non governa: si spengono nel materiale
	for n in _lei.find_children("*", "MeshInstance3D", true, false):
		var g := n as MeshInstance3D
		for i in g.get_surface_override_material_count():
			var m := g.get_active_material(i) as ShaderMaterial
			if m and m.shader and m.shader.resource_path.ends_with("medusa_campana.gdshader"):
				m.set_shader_parameter(&"scurisci", CAMPANA_SCURA if si else 0.0)
	var c := CorpoLei.di(_lei)
	if c == null:
		return
	for k: StringName in [&"luce", &"cuore", &"crepe", &"faro", &"capillari", &"vene"]:
		if si:
			c.mette(k, 0.0, 0.01)
		else:
			c.lascia(k)


func _cambia(f: Fase) -> void:
	if f == Fase.CALMA or f == Fase.LONTANA or f == Fase.PRESA:
		_spenta(false)
	super(f)


func _exit_tree() -> void:
	_spenta(false)
	super()


func _prendi() -> void:
	if scena == null:
		super()
		return
	if scena.in_corso():
		return
	_cambia(Fase.PRESA)
	# (il conto delle prese troppo vicine vale per tutto il gioco)
	_ultima_presa = SensoDiLei.adesso()
	presa.emit()
	# lei adesso è alle tue spalle: quello che vedi è solo l'ombra
	_lei.visible = false
	_luce.visible = false
	scena.comincia()
