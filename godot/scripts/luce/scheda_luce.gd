class_name SchedaLuce
extends Resource
## La luce di una zona in uno stato (viva, morta...): il riempimento, l'esposizione, il contrasto, la nebbia, il fuoco. La
## scrive sull'Environment solo RegiaLuce, sfumando da una scheda all'altra. Una riga della tavola di
## docs/visione/reparti/luce.md, 3.3. I file stanno in res://scripts/luce/schede/<zona>_<stato>.tres.

## C chiara, L leggibile, B buia, N nera (libera, al massimo 4 s): le soglie sono in tools/luce/misura_luce.py.
enum Classe { C, L, B, N }

@export var classe := Classe.B
## Il riempimento: la luce che viene dall'alto e quella dal basso. Dà un verso ai piani, non serve a vedere: con le sole
## schede e tutte le luci spente la zona deve bocciare (mediana sotto 3).
@export_group("Riempimento")
@export var alto := Color(0.10, 0.16, 0.24)
@export var basso := Color(0.03, 0.02, 0.04)
@export_range(0.0, 4.0, 0.01) var energia := 0.8
@export_group("Immagine")
@export_range(0.1, 4.0, 0.01) var esposizione := 1.3
## Il contrasto dell'AgX (1,0-1,15).
@export_range(0.8, 1.4, 0.01) var contrasto := 1.05
## Il nome della gradazione (la LUT la mette la squadra post-camera, che legge RegiaLuce.scheda().grado).
@export var grado: StringName = &""
@export_group("Aria")
@export_range(0.0, 0.1, 0.0005) var nebbia := 0.005
## Da dove si sfoca lontano, e in quanti metri (m).
@export var fuoco := 14.0
@export var fuoco_sfuma := 10.0
@export_group("Guadagni per ruolo")
## Moltiplicano le luci con la meta "ruolo_luce" (RegiaLuce.ruolo): per accordare una zona senza toccare le sue lampade.
@export_range(0.0, 4.0, 0.01) var chiave := 1.0
@export_range(0.0, 4.0, 0.01) var contro := 1.0
@export_range(0.0, 4.0, 0.01) var accento := 1.0
@export_range(0.0, 4.0, 0.01) var pratica := 1.0


## Mette qui la via di mezzo fra [param a] e [param b] ([param k] 0..1). L'esposizione si sfuma in diaframmi.
func mischia(a: SchedaLuce, b: SchedaLuce, k: float) -> void:
	classe = b.classe if k > 0.5 else a.classe
	grado = b.grado if k > 0.5 else a.grado
	alto = a.alto.lerp(b.alto, k)
	basso = a.basso.lerp(b.basso, k)
	energia = lerpf(a.energia, b.energia, k)
	esposizione = exp(lerpf(log(maxf(a.esposizione, 0.01)), log(maxf(b.esposizione, 0.01)), k))
	contrasto = lerpf(a.contrasto, b.contrasto, k)
	nebbia = lerpf(a.nebbia, b.nebbia, k)
	fuoco = lerpf(a.fuoco, b.fuoco, k)
	fuoco_sfuma = lerpf(a.fuoco_sfuma, b.fuoco_sfuma, k)
	chiave = lerpf(a.chiave, b.chiave, k)
	contro = lerpf(a.contro, b.contro, k)
	accento = lerpf(a.accento, b.accento, k)
	pratica = lerpf(a.pratica, b.pratica, k)


func copia(da: SchedaLuce) -> void:
	mischia(da, da, 1.0)


## Il guadagno di un ruolo (&"chiave", &"contro", &"accento", &"pratica").
func guadagno(ruolo: StringName) -> float:
	match ruolo:
		&"chiave":
			return chiave
		&"contro":
			return contro
		&"accento":
			return accento
		&"pratica":
			return pratica
	return 1.0


## Quanto è chiara, per sapere se si va verso il buio (la sfumata è più lenta).
func peso() -> float:
	return esposizione * energia * (alto.get_luminance() + basso.get_luminance())
