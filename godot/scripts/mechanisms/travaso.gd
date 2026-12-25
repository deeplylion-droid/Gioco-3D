class_name Travaso
extends Node3D
## Un tubo fra due vasche (WaterTank), con una valvola: l'acqua va da sola dalla più alta alla più bassa, finché i peli non
## sono pari o la bocca resta scoperta. Litri veri: quelli che escono da una entrano nell'altra, col loro colore. Con
## [member a] vuota è uno scarico (l'acqua se ne va dalla nave).
##   var t := Travaso.new(); t.da = vasca_alta; t.a = vasca_bassa; t.position = bocca; add_child(t); t.apertura = 1.0
## Chi sta in acqua sente la corrente verso la bocca ([member tira] m/s a ridosso). La valvola la muove chi vuole: un
## [member valvola] (PowerSource, anche una turbina: conta la sua energia) o [member apertura] a mano.

signal scorre(litri_al_secondo: float)

@export var da: WaterTank
@export var a: WaterTank
@export var valvola: PowerSource
@export_range(0.0, 1.0) var apertura := 0.0
## Litri al secondo con un metro di dislivello e la valvola tutta aperta.
@export var portata := 12.0
## La corrente per chi nuota: m/s vicino alla bocca, e fin dove si sente (m).
@export var tira := 2.4
@export var raggio := 5.0
## Quota della bocca nel mondo (NAN: quella di questo nodo).
@export var bocca := NAN

## Litri al secondo adesso (positivi da [member da] ad [member a]).
var flusso := 0.0
var _iscritto: WaterTank


func _physics_process(delta: float) -> void:
	if da == null:
		return
	if valvola:
		apertura = float(valvola.get(&"energy")) if &"energy" in valvola and valvola.powered else (1.0 if valvola.powered else 0.0)
	var q := bocca if not is_nan(bocca) else global_position.y
	var su := maxf(da.get_surface_global_y() - q, 0.0) if da.get_liters() > 0.001 else 0.0
	var giu := maxf(a.get_surface_global_y() - q, 0.0) if a and a.get_liters() > 0.001 else 0.0
	var d := su - giu
	var voluto := signf(d) * sqrt(absf(d)) * portata * apertura if absf(d) > 0.002 else 0.0
	flusso = lerpf(flusso, voluto, 1.0 - exp(-5.0 * delta))
	if absf(flusso) < 0.01:
		flusso = 0.0
	var fonte := da if flusso > 0.0 else a
	var arrivo := a if flusso > 0.0 else da
	if flusso != 0.0 and fonte:
		var l := absf(flusso) * delta
		if arrivo:
			# (non oltre il pari, e non più di quanto ci sta)
			l = minf(l, maxf(arrivo.max_fill - arrivo.fill, 0.0) * arrivo.capacity_liters)
		var mix := fonte.mix
		var dati := fonte.versa(l)
		if arrivo and dati > 0.0:
			arrivo.ricevi_da_tubo(dati, mix)
		if dati <= 0.0:
			flusso = 0.0
	_corrente(fonte if flusso != 0.0 else null)
	scorre.emit(flusso)


func _corrente(fonte: WaterTank) -> void:
	if _iscritto != fonte and is_instance_valid(_iscritto):
		_iscritto.volume().togli_risucchio(self)
	_iscritto = fonte
	if fonte:
		fonte.volume().metti_risucchio(self, tira * clampf(absf(flusso) / maxf(portata, 0.01), 0.0, 1.0), raggio)


func _exit_tree() -> void:
	_corrente(null)
