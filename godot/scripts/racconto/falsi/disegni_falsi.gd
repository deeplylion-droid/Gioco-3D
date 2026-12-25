class_name DisegniFalsi
extends Node3D
## I quattro incroci dei disegni falsi: la regola è una, «l'acqua dice la verità», e nessuno la spiega.
##   J1 la bugia: il falso è grande e in luce, il vero mezzo coperto. J2 la firma: uno zoccolo al posto del sorriso.
##   J3 quello sotto: un foglio solo, il sorriso alla rovescia; sotto c'è una prova venuta male, e sotto ancora il vero. J4 il no: due fogli di cera, uguali; il bambino col
##   cubo guarda quello dell'alba e scuote la testa.
## Chi segue un falso non muore e non si perde: passa sul bordo di un boccaporto, lei cerca a tentoni, e torna allo stesso incrocio, dove il
## foglio falso è cambiato (J1: non c'è più, e sembra un posto nuovo; gli altri: qualcuno ci ha disegnato lei, ogni giro più vicina).
## Bagnare un foglio costa: lei va dove gocciola.
##
## La scena (labirinto) dà i posti e chiama: [method incrocio] per ognuno, [method entrato_sbagliato] e [method tornato] dai suoi varchi.

signal cambiato(quale: int)

## Quanti litri devono cadere in un incrocio perché lei arrivi.
const LITRI_CHE_CHIAMANO := 2.5
## Quanto sono grandi rispetto a un A3 (carta da pacchi, 48 cm): devono leggersi camminando. I pannelli del labirinto sono larghi 63 cm.
const GRANDE := 1.62

## costo_verita = 0: bagnare non la chiama.
@export var costo_verita := 1.0
## La vasca sotto la griglia (AcquaDiLei, modo MANO).
@export var acqua: AcquaDiLei

var incroci := {}


## Prepara l'incrocio [param n] (1-4). [param vero] e [param falso]: dove stanno i due fogli (origine sul muro, +Z in fuori); al J3 il falso
## copre il vero, stesso posto. [param boccaporto]: il punto d'uscita di lei sulla strada sbagliata.
func incrocio(n: int, vero: Transform3D, falso: Transform3D, boccaporto: Node3D = null) -> void:
	var d := {"boccaporto": boccaporto, "litri": 0.0, "giri": 0}
	if n == 3:
		d.falso = _foglio(&"j3_falso", falso, true, &"j3_vero", GRANDE, -2.0)
		d.vero = d.falso
	else:
		d.vero = _foglio(StringName("j%d_vero" % n), vero, false, &"", GRANDE, 3.0)
		d.falso = _foglio(StringName("j%d_falso" % n), falso, n != 4, &"", 1.78 if n == 1 else GRANDE, -1.5)
	incroci[n] = d
	for f: FoglioBagnabile in ([d.falso] if n == 3 else [d.vero, d.falso]):
		f.gocciola.connect(func(litri: float, _p: Vector3): _gocciola(n, litri))


func _foglio(quale: StringName, dove: Transform3D, falso: bool, sotto: StringName, grande: float, storto: float) -> FoglioBagnabile:
	var f := FoglioBagnabile.new()
	f.name = "Foglio_" + quale
	f.disegno = quale
	f.falso = falso and sotto == &""
	f.sotto = sotto
	f.in_mezzo = &"j3_prova" if sotto != &"" else &""
	f.grande = grande
	f.storto = storto
	add_child(f)
	f.global_transform = dove * Transform3D(Basis(Vector3.BACK, deg_to_rad(storto)), Vector3.ZERO)
	return f


func _gocciola(n: int, litri: float) -> void:
	var d: Dictionary = incroci[n]
	d.litri += litri * costo_verita
	if d.litri >= LITRI_CHE_CHIAMANO and acqua and d.boccaporto:
		if acqua.chiama(d.boccaporto):
			d.litri = 0.0


## Chi gioca ha preso la strada sbagliata all'incrocio [param n]: è sul bordo della buca.
func entrato_sbagliato(n: int) -> void:
	var d: Dictionary = incroci.get(n, {})
	if d.is_empty():
		return
	d.giri += 1
	d["da_cambiare"] = true
	if acqua and d.boccaporto:
		acqua.chiama(d.boccaporto)


## È di nuovo all'incrocio [param n]. Il foglio falso cambia solo se nessuno lo sta guardando; se no aspetta.
func tornato(n: int) -> void:
	var d: Dictionary = incroci.get(n, {})
	if d.is_empty() or not d.get("da_cambiare", false):
		return
	var f: FoglioBagnabile = d.falso
	if Vista.vede(f):
		return
	d["da_cambiare"] = false
	if n == 1:
		f.togli()
	else:
		f.aggiungi_lei(d.giri)
	cambiato.emit(n)
