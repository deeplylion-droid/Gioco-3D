class_name MemoriaZona
extends Resource
## La memoria di una zona, cotta da tools/superfici/cuoci_memoria.sh: dove la nave e' bagnata, dove e' ferro, dove sono passate le
## mani dei bambini, quando arriva lei. L'immagine e' il volume a fette, una sopra l'altra (larga dx, alta dy * dz).

@export var fette: Image
@export var dimensioni := Vector3i.ONE
## La scatola nello spazio della zona (non del mondo): chi la applica dice dov'e' la zona.
@export var minimo := Vector3.ZERO
@export var misura := Vector3.ONE
# (nessuna funzione qui: lo script lo carica anche il thread, dentro i .tres; il volume lo fa Superfici.volume_di)
