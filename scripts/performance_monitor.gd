extends Label

const SAMPLE_COUNT := 240
const SETTINGS := preload("res://scripts/performance_settings.gd")

var intervals := PackedFloat32Array()
var cursor := 0
var count := 0
var refresh_left := 0.0
var rtt_ms := -1
var last_frame_usec := 0


func _ready() -> void:
	name = "PerformanceMonitor"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	add_theme_font_size_override("font_size", 18)
	add_theme_constant_override("outline_size", 7)
	add_theme_color_override("font_outline_color", Color("101917"))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	position += Vector2(-210, 62)
	intervals.resize(SAMPLE_COUNT)
	visible = bool(SETTINGS.read().get_value("display", "monitor", false))
	set_process(visible)


func toggle() -> void:
	visible = not visible
	set_process(visible)
	if visible:
		count = 0
		cursor = 0
		refresh_left = 0.0
		last_frame_usec = 0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var interval_ms := float(now - last_frame_usec) / 1000.0
	var first := last_frame_usec == 0
	last_frame_usec = now
	if first:
		return
	intervals[cursor] = interval_ms
	cursor = (cursor + 1) % SAMPLE_COUNT
	count = mini(count + 1, SAMPLE_COUNT)
	refresh_left -= interval_ms * 0.001
	if refresh_left > 0.0:
		return
	refresh_left = 0.5
	var ordered := intervals.slice(0, count)
	ordered.sort()
	var total := 0.0
	for interval in ordered:
		total += interval
	var average := total / count
	var line := "%d FPS  ·  MEDIA %.0f  ·  %.1f ms" % [Engine.get_frames_per_second(), 1000.0 / maxf(average, 0.001), average]
	if count >= 100:
		var tail := maxi(1, ceili(count * 0.01))
		var slow_total := 0.0
		for index in range(count - tail, count):
			slow_total += ordered[index]
		line += "  ·  1%% BAJO %.0f" % (1000.0 * tail / maxf(slow_total, 0.001))
	var video_memory := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	line += "\nRENDER %.0f DRAWS" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	if video_memory > 0:
		line += "  ·  VRAM %.0f MiB" % (video_memory / 1048576.0)
	if rtt_ms >= 0:
		line += "  ·  RTT %d ms" % rtt_ms
	text = line
