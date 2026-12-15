extends RefCounted

const PATH := "user://graphics_settings.cfg"
const QUALITY_LEVELS := ["low", "medium", "high", "ultra", "extreme", "custom"]
const QUALITY_NAMES := ["BAJO", "MEDIO", "ALTO", "ULTRA", "RENDIMIENTO EXTREMO", "PERSONALIZADO"]
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const FPS_LIMITS := [0, 60, 100, 120, 144, 165, 240, 280]
const MSAA := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X]


static func read() -> ConfigFile:
	var config := ConfigFile.new()
	var result := config.load(PATH)
	if result != OK and result != ERR_FILE_NOT_FOUND:
		push_warning("No se pudo leer la configuración gráfica: %s" % error_string(result))
	return config


static func save(config: ConfigFile) -> void:
	var result := config.save(PATH)
	if result != OK:
		push_warning("No se pudo guardar la configuración gráfica: %s" % error_string(result))


static func browser_lan() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("window.deadzoneLocalRoom === true"))


static func browser_lan_low_power() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("window.deadzoneBrowserProfile?.lowPower === true"))


static func quality(config: ConfigFile, local_room := false) -> String:
	var default_level := "low" if OS.has_feature("web") else "medium"
	if local_room:
		default_level = "low" if browser_lan_low_power() else "medium"
	var key := "lan_quality" if local_room else "quality"
	var level := str(config.get_value("graphics", key, default_level))
	return level if level in QUALITY_LEVELS else default_level


static func apply_display(window: Window, config: ConfigFile, change_window: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = FPS_LIMITS[clampi(int(config.get_value("display", "fps", 0)), 0, FPS_LIMITS.size() - 1)]
	# Retain the renderer's command-line override for uncapped benchmarks.
	if not OS.get_cmdline_args().has("--disable-vsync"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if config.get_value("display", "vsync", true) else DisplayServer.VSYNC_DISABLED)
	if not change_window:
		return
	match int(config.get_value("display", "mode", 0)):
		1:
			window.mode = Window.MODE_FULLSCREEN
		2:
			window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		_:
			window.mode = Window.MODE_WINDOWED
			var resolution := clampi(int(config.get_value("display", "resolution", 0)), 0, RESOLUTIONS.size() - 1)
			window.size = RESOLUTIONS[resolution]
