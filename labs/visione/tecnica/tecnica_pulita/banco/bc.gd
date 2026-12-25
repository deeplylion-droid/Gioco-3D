extends SceneTree
func _initialize():
	var rd := RenderingServer.get_rendering_device()
	for f in ["s3tc", "bptc", "etc2", "astc", "rgtc"]:
		print("BC ", f, " ", RenderingServer.has_os_feature(f))
	print("BC7 campionabile: ", rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_BC7_UNORM_BLOCK, RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT))
	print("BC1 campionabile: ", rd.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_BC1_RGB_UNORM_BLOCK, RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT))
	var prima := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
	print("BC base texture MB ", prima / 1e6, " video MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6)
	var im := Image.create_empty(2048, 2048, true, Image.FORMAT_RGBA8); im.fill(Color(0.3, 0.5, 0.2)); 
	var e := im.compress(Image.COMPRESS_BPTC)
	var t := ImageTexture.create_from_image(im)
	RenderingServer.force_sync()
	print("BC una 2048 BC7 con mipmap: ", (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) - prima) / 1e6, " MB (formato ", im.get_format(), ", dati ", im.get_data_size() / 1e6, ")", e, t.get_size())
	quit()
