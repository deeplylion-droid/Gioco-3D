class_name SuoniShow
## I suoni delle quinte (assets/show_quinte/audio, li fa assets_src/show_quinte/suoni.py): fuori dal catalogo comune.

const CARTELLA := "res://assets/show_quinte/audio/"


static func stream(nome: String) -> AudioStream:
	var p := CARTELLA + nome + ".ogg"
	return load(p) as AudioStream if ResourceLoader.exists(p) else null


## Un suono in un punto del mondo; si libera da solo.
static func suona(da: Node, nome: String, dove: Vector3, volume := 0.0, tono := 1.0) -> AudioStreamPlayer3D:
	var s := stream(nome)
	if s == null or not da.is_inside_tree():
		return null
	var p := fai(da, s, volume + Audio.ALZA_COSE, tono)
	p.finished.connect(p.queue_free)
	p.global_position = dove
	p.play()
	return p


## Un suono continuo, attaccato a [param da]; parte zitto.
static func continuo(da: Node, nome: String, volume := -60.0) -> AudioStreamPlayer3D:
	var s := stream(nome)
	if s == null:
		return null
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		(s as AudioStreamOggVorbis).loop = true
	return fai(da, s, volume, 1.0)


static func fai(da: Node, s: AudioStream, volume: float, tono: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = volume
	p.pitch_scale = tono
	p.unit_size = 7.0
	p.max_distance = 45.0
	p.bus = &"Effetti" if AudioServer.get_bus_index(&"Effetti") >= 0 else &"Master"
	da.add_child(p)
	return p
