class_name MemoriaZona
extends Resource
## La memoria di una zona, cotta da tools/superfici/cuoci_memoria.sh: dove la nave e' bagnata, dove e' ferro, dove sono passate le
## mani dei bambini, quando arriva lei. L'immagine e' il volume a fette, una sopra l'altra (larga dx, alta dy * dz).

@export var fette: Image
@export var dimensioni := Vector3i.ONE
## La scatola nello spazio della zona (non del mondo): chi la applica dice dov'e' la zona.
@export var minimo := Vector3.ZERO
@export var misura := Vector3.ONE

var _volume: ImageTexture3D


func volume() -> ImageTexture3D:
	if _volume == null:
		var im: Array[Image] = []
		for z in dimensioni.z:
			im.append(fette.get_region(Rect2i(0, z * dimensioni.y, dimensioni.x, dimensioni.y)))
		_volume = ImageTexture3D.new()
		_volume.create(Image.FORMAT_RGBA8, dimensioni.x, dimensioni.y, dimensioni.z, false, im)
	return _volume
