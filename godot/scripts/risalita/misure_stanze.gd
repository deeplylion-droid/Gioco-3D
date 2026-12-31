class_name MisureStanze
extends RefCounted
## Le misure delle stanze della Risalita che servono anche a chi le mette al loro posto (RisalitaGioco): stanno qui e non negli script delle
## stanze, che la sala se no compilerebbe tutti, 16.000 righe, prima di aprirsi.

## Fiume: il muro nord del capannone, nelle sue coordinate.
const FIUME_X0 := -41.0
## Infermeria: mezza profondità e le due porte.
const INFERMERIA_L := 3.2
const INFERMERIA_PORTA_SUD := 1.6
const INFERMERIA_PORTA_NORD := -2.2
## Stanza delle pozze: mezzo lato, lo spessore dei muri e la porta stagna.
const POZZE_MEZZA := 4.0
const POZZE_MURO := 0.2
const POZZE_PORTA_X := -1.7
