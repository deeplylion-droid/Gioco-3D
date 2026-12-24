class_name AcquaFossa
extends AcquaDiLei
## Lei nella fossa dell'orchestra: la regola è quella di sempre (AcquaDiLei), cambia solo la luce. Qui il suo corpo non si
## deve ancora vedere: esce in controluce, la sua lampada le sta dietro, bassa, sul pelo dell'acqua. Una sagoma nera
## orlata di rosa.

const LUCE_DIETRO := 3.2

## La scena della presa: sul telo, in ombra ([PresaInOmbra]). Senza, quella di sempre.
var scena: PresaInOmbra


func _esci() -> void:
	super()
	if _lei and _luce and _luce.get_parent() == _lei:
		_luce.position = Vector3(0.0, 1.15, -1.5)
		_luce.light_energy = LUCE_DIETRO
		_luce.omni_range = 6.5


func _prendi() -> void:
	if scena == null:
		super()
		return
	if scena.in_corso():
		return
	_cambia(Fase.PRESA)
	presa.emit()
	# lei adesso è alle tue spalle: quello che vedi è solo l'ombra
	_lei.visible = false
	_luce.visible = false
	scena.comincia()
