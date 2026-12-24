extends SceneTree
func _init():
	var cl := ["AudioEffectReverb","AudioEffectCompressor","AudioEffectHardLimiter","AudioEffectLimiter","AudioEffectDelay","AudioEffectEQ10","AudioEffectFilter","AudioEffectLowPassFilter","AudioEffectHighShelfFilter","AudioEffectBandPassFilter","AudioEffectSpectrumAnalyzer","AudioEffectCapture","AudioEffectRecord","AudioEffectPanner","AudioEffectStereoEnhance","AudioEffectPitchShift","AudioEffectDistortion","AudioEffectChorus","AudioEffectPhaser","AudioEffectAmplify","AudioStreamPolyphonic","AudioStreamSynchronized","AudioStreamInteractive","AudioStreamPlaylist","AudioStreamGenerator","AudioStreamRandomizer","AudioStreamPlayer3D","AudioStreamPlayer","AudioStreamOggVorbis","AudioStreamWAV"]
	for c in cl:
		if not ClassDB.class_exists(c):
			print(c, " NON ESISTE"); continue
		var o := []
		for p in ClassDB.class_get_property_list(c, true):
			if p.usage & PROPERTY_USAGE_EDITOR: o.append(p.name)
		print(c, ": ", ", ".join(o))
	var a := []
	for p in ClassDB.class_get_property_list("Area3D", true):
		if "reverb" in p.name or "audio" in p.name: a.append(p.name)
	print("Area3D: ", a)
	for m in ClassDB.class_get_method_list("AudioStreamPlaybackPolyphonic", true): print("poly ", m.name)
	for m in ClassDB.class_get_method_list("AudioServer", true): printraw(m.name, " ")
	print("")
	print("tutte: ", Array(ClassDB.get_class_list()).filter(func(x): return x.begins_with("AudioEffect") or x.begins_with("AudioStream")))
	quit()
