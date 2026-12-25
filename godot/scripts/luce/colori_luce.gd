class_name ColoriLuce
extends RefCounted
## La lingua dei colori: ogni luce ha un padrone (docs/visione/DECISIONI.md, motivo 13). È l'unico posto dove si
## scrivono i colori delle luci: chi mette una luce prende il colore da qui, non ne inventa un altro.
##   luce.light_color = ColoriLuce.TEMPESTA
## Regole: il rosa solo dove c'è lei (o l'agnellino, o l'acqua sua); il turchese solo i bambini, e non pulsa mai; il verde
## solo dove la strada è giusta; il giallo dove si respira; il rosso mai da solo, sempre con una seconda tinta fredda.

## La nave che muore.
const NAVE := Color(1.0, 0.09, 0.04)
## Il neon freddo che muore (la luce del corridoio approvato dall'autore).
const NEON := Color(0.76, 0.98, 0.90)

## La tempesta: la luna e il respiro, il lampo, e la stessa luce sotto il pelo dell'acqua.
const TEMPESTA := Color(0.55, 0.72, 1.0)
const LAMPO := Color(0.74, 0.82, 1.0)
const TEMPESTA_SOTTO := Color(0.30, 0.78, 0.66)

## Lei: calma, in caccia, ferita o attirata. Chi vuole il rosa del momento legge LuceDiLei.colore.
const LEI := Color(1.0, 0.45, 0.75)
const LEI_CACCIA := Color(1.0, 0.18, 0.58)
const LEI_FERITA := Color(0.62, 0.36, 1.0)

## I bambini (il cubo).
const BAMBINI := Color(0.20, 0.85, 0.78)
## La via giusta.
const VIA := Color(0.35, 1.0, 0.50)
## Il riparo.
const RIPARO := Color(1.0, 0.70, 0.38)
## Tu e le scialuppe.
const TU := Color(1.0, 0.45, 0.10)

## Le luci di scena dell'atto III.
const SCENA_FARO := Color(1.0, 0.97, 0.92)
const SCENA_AMBRA := Color(1.0, 0.62, 0.22)
const SCENA_MAGENTA := Color(1.0, 0.16, 0.62)


## Il colore di lei per quanto caccia ([param caccia] 0..1) e quanto è ferita o attirata ([param ferita] 0..1).
static func di_lei(caccia: float, ferita := 0.0) -> Color:
	return LEI.lerp(LEI_CACCIA, clampf(caccia, 0.0, 1.0)).lerp(LEI_FERITA, clampf(ferita, 0.0, 1.0))
