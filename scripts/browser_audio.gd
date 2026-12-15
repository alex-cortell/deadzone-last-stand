extends RefCounted

static var initialized := false
static var available := false


static func is_available() -> bool:
	if not initialized:
		initialized = true
		available = OS.has_feature("web") and bool(JavaScriptBridge.eval("window.deadzoneBrowserAudio != null"))
	return available


static func play(name: String, volume_db: float, loop := false, pitch := 1.0) -> void:
	if not is_available():
		return
	JavaScriptBridge.eval(
		"window.deadzoneBrowserAudio.play(%s, %f, %s, %f)" % [
			JSON.stringify(name), db_to_linear(volume_db), JSON.stringify(loop), pitch
		]
	)


static func stop(name: String) -> void:
	if is_available():
		JavaScriptBridge.eval("window.deadzoneBrowserAudio.stop(%s)" % JSON.stringify(name))


static func tone(
	key: String, frequencies: Array[float], note_length: float, volume_db: float,
	attack := 0.025, release := 0.09
) -> void:
	if not is_available():
		return
	var values := []
	for frequency in frequencies:
		values.append(frequency)
	JavaScriptBridge.eval(
		"window.deadzoneBrowserAudio.tone(%s, %s, %f, %f, %f, %f)" % [
			JSON.stringify(key), JSON.stringify(values), note_length,
			db_to_linear(volume_db), attack, release
		]
	)
