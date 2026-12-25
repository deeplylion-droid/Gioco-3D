class_name IncrociLabirinto
extends Node3D
## I quattro incroci dentro il labirinto dei cieli (LabirintoCieli, squadra fiume): i fogli sui suoi segnaposto, lei sotto la griglia che
## cerca a tentoni dalle buche, il bambino col cubo dietro la grata del quarto. Innesto: innesti/fiume/31_racconto_falsi.tscn.
## Senza labirinto non fa niente.

## Il bordo della buca dove sbatte la mano: quello verso chi arriva, sempre a nord.
const MEZZA_BUCA := 0.55
## Di quanto salgono i fogli sui segnaposto (m): a sinistra il centro è a 1,25 m dalla griglia, a misura di bambino; a destra 12 cm di più, o li
## copre la lancia (giro_labirinto.gd).
const ALZA := 0.08
const ALZA_DESTRA := 0.20

var strada: StradaFalsi
var acqua: AcquaDiLei
var cubo: Bambino
var no: DiceNo


func _ready() -> void:
	var casa := get_parent()
	var lab := (casa.get(&"labirinto") if casa else null) as Node3D
	if lab == null:
		return
	# (stesse coordinate della zona)
	global_transform = (casa as Node3D).global_transform
	acqua = AcquaDiLei.new()
	acqua.name = "LeiSottoLaGriglia"
	acqua.modo = AcquaDiLei.Modo.MANO
	acqua.letale = false     # (chi sbaglia non muore: lei cerca a tentoni e torna sotto)
	acqua.chiave_zona = &"labirinto_cieli"
	acqua.pelo = to_global(Vector3(0, LabirintoCieli.PELO, 0)).y
	acqua.profondita = LabirintoCieli.PELO
	acqua.zona_raggio = 16.0
	var bocche := {}
	var posti := {}
	for n in 4:
		var i := lab.get_node("Incrocio%d" % (n + 1)) as Node3D
		var m := Marker3D.new()
		m.name = "Mano%d" % (n + 1)
		add_child(m)
		m.global_transform = Transform3D(global_basis * Basis(Vector3.UP, PI), (i.get_node(^"Boccaporto") as Node3D).global_position + global_basis * Vector3(0, 0, -MEZZA_BUCA))
		bocche[n + 1] = m
		acqua.punti_uscita.append(m)
		var vero := i.get_node(^"Foglio" if n == 2 else ^"FoglioVero") as Node3D
		var due: Array[Node3D] = []
		for k: Node3D in [vero, vero if n == 2 else i.get_node(^"FoglioFalso") as Node3D]:
			var su := Marker3D.new()
			add_child(su)
			su.global_transform = k.global_transform.translated(global_basis.y * (ALZA_DESTRA if n != 2 and (k == vero) != (n == 0) else ALZA))
			due.append(su)
		posti[n + 1] = due
	add_child(acqua)
	strada = StradaFalsi.new()
	strada.name = "Strada"
	add_child(strada)
	strada.prepara(acqua, bocche, posti)
	if lab.has_method(&"apri_rientro"):
		strada.quinta.connect(Callable(lab, &"apri_rientro"))
	_bambino(lab.get_node(^"Incrocio4/Bambino") as Node3D)


func _bambino(posto: Node3D) -> void:
	cubo = (load("res://scenes/creature/bambino_cubo.tscn") as PackedScene).instantiate() as Bambino
	cubo.name = "BambinoDelNo"
	cubo.modalita = Bambino.Modalita.OSSERVA
	cubo.distanza_fuga = 0.0
	cubo.gira_il_corpo = false
	cubo.inclina_ogni = 0.0
	add_child(cubo)
	# (un po' a sinistra di chi arriva: in mezzo lo coprirebbe la lancia)
	cubo.global_transform = posto.global_transform.translated(global_basis.z * 0.35)
	# (lui sta in un filo di luce turchese: il gesto si deve leggere)
	var l := OmniLight3D.new()
	l.name = "LuceDelNo"
	l.set_meta(&"risveglio_ignora", true)
	l.light_color = Color(0.35, 0.95, 0.90)
	l.light_energy = 1.7
	l.omni_range = 3.2
	add_child(l)
	l.global_position = cubo.to_global(Vector3(0.45, 1.05, 0.75))      # (bassa: si devono vedere anche le scarpe sulla griglia; fiume, 25 dicembre)
	no = DiceNo.new()
	no.name = "DiceNo"
	no.foglio = strada.falsi.incroci[4].falso
	cubo.add_child(no)
