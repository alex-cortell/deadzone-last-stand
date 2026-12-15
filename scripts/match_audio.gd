extends Node

const MATCH_SCORE := preload("res://assets/audio/district_pulse.wav")
const FLIGHT_LOOPS := {
	"aboard": preload("res://assets/audio/dropship_engine.wav"),
	"freefall": preload("res://assets/audio/freefall_wind.wav"),
	"parachute": preload("res://assets/audio/canopy_wind.wav"),
}
const FLIGHT_CUES := {
	"freefall": preload("res://assets/audio/dropship_jump.wav"),
	"parachute": preload("res://assets/audio/canopy_open.wav"),
	"landed": preload("res://assets/audio/landing.wav"),
}
const FOOTSTEP := preload("res://assets/audio/footstep.wav")
const DAMAGE := preload("res://assets/audio/hit_feedback.wav")
const RESULT := preload("res://assets/audio/result_sting.wav")
const BROWSER_AUDIO := preload("res://scripts/browser_audio.gd")

var score: AudioStreamPlayer
var flight: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var last_stage := ""
var last_phase := ""
var last_health := -1.0
var last_armor := -1
var footstep_time := 0.0


static func make_player(parent: Node, bus_name: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	if AudioServer.get_bus_index(bus_name) >= 0:
		player.bus = bus_name
	player.volume_db = volume
	parent.add_child(player)
	return player


static func loop_stream(source: AudioStreamWAV) -> AudioStreamWAV:
	var stream := source.duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(source.get_length() * source.mix_rate)
	return stream


func _ready() -> void:
	if BROWSER_AUDIO.is_available():
		return
	score = make_player(self, "Music", -15.0)
	score.stream = loop_stream(MATCH_SCORE)
	flight = make_player(self, "SFX", -17.0)
	for index in 4:
		voices.append(make_player(self, "SFX", -9.0))


func update_match(delta: float, phase: String, actor: NetworkOperator) -> void:
	if phase != last_phase:
		if phase in ["deployment", "playing"]:
			if BROWSER_AUDIO.is_available():
				BROWSER_AUDIO.play("district_pulse.wav", -15.0, true)
			elif not score.playing:
				score.play()
		else:
			if BROWSER_AUDIO.is_available():
				BROWSER_AUDIO.stop("district_pulse.wav")
			else:
				score.stop()
			if phase == "finished":
				_play(RESULT, -11.0)
		last_phase = phase
	var active := actor != null and actor.alive and phase in ["deployment", "playing"]
	var stage := actor.deployment_state if active else ""
	if stage != last_stage:
		if BROWSER_AUDIO.is_available():
			BROWSER_AUDIO.stop("dropship_engine.wav")
			BROWSER_AUDIO.stop("freefall_wind.wav")
			BROWSER_AUDIO.stop("canopy_wind.wav")
		else:
			flight.stop()
		if FLIGHT_LOOPS.has(stage):
			if BROWSER_AUDIO.is_available():
				BROWSER_AUDIO.play(FLIGHT_LOOPS[stage].resource_path.get_file(), -17.0, true)
			else:
				flight.stream = loop_stream(FLIGHT_LOOPS[stage])
				flight.play()
		if not last_stage.is_empty() and FLIGHT_CUES.has(stage):
			_play(FLIGHT_CUES[stage], -6.0)
		last_stage = stage
	if not active:
		last_health = -1.0
		last_armor = -1
		footstep_time = 0.0
		return
	if phase == "playing" and last_health >= 0.0 and (actor.health < last_health or actor.armor < last_armor):
		_play(DAMAGE, -13.0)
	last_health = actor.health
	last_armor = actor.armor
	if stage != "landed" or actor.visual_air != 0 or actor.velocity.length_squared() < 38.0 * 38.0:
		footstep_time = 0.0
		return
	footstep_time -= delta
	if footstep_time <= 0.0:
		footstep_time = clampf(65.0 / actor.velocity.length(), 0.27, 0.56)
		_play(FOOTSTEP, -19.0, randf_range(0.88, 1.12))


func _play(stream: AudioStream, volume: float, pitch := 1.0) -> void:
	if BROWSER_AUDIO.is_available():
		BROWSER_AUDIO.play(stream.resource_path.get_file(), volume, false, pitch)
		return
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stream = stream
	voice.volume_db = volume
	voice.pitch_scale = pitch
	voice.play()
