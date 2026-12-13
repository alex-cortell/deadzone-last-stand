extends Node3D
## Presentation of a server-confirmed opening. Nothing here changes loot ownership.

const RELEASE_PROGRESS := 0.64

var lid: Node3D
var latch: Node3D
var lamp: OmniLight3D
var sparks: CPUParticles3D
var voice: AudioStreamPlayer3D
var last_progress := -1.0
var cue_phase := 0
var special := false


func configure(pivot: Node3D, lock: Node3D, height: float, accent: Color, dramatic: bool) -> void:
	lid = pivot
	latch = lock
	special = dramatic
	lamp = OmniLight3D.new()
	lamp.light_color = accent
	lamp.light_energy = 0.0
	lamp.omni_range = 2.8 if special else 1.75
	lamp.shadow_enabled = false
	lamp.position = Vector3(0, height + 0.18, 0.12)
	add_child(lamp)
	sparks = CPUParticles3D.new()
	sparks.position = Vector3(0, height, 0.06)
	sparks.emitting = false
	sparks.one_shot = true
	sparks.amount = 22 if special else 10
	sparks.explosiveness = 0.87
	sparks.lifetime = 0.42
	sparks.direction = Vector3.UP
	sparks.spread = 63.0
	sparks.gravity = Vector3.DOWN * 5.2
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 2.4
	var chip := BoxMesh.new()
	chip.size = Vector3(0.022, 0.043, 0.022)
	var material := StandardMaterial3D.new()
	material.albedo_color = accent
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chip.material = material
	sparks.mesh = chip
	add_child(sparks)
	voice = AudioStreamPlayer3D.new()
	voice.max_distance = 15.0
	voice.volume_db = -13.0
	add_child(voice)


func present(progress: float, accent: Color, cues: Array[AudioStreamWAV]) -> void:
	if progress == last_progress:
		return
	if progress < last_progress:
		cue_phase = 0
		sparks.emitting = false
		voice.stop()
	last_progress = progress
	var unlock := smoothstep(0.0, 0.22, progress)
	latch.rotation.x = -unlock * 0.85
	lid.rotation.x = -1.33 * smoothstep(0.19, 0.90, progress)
	lid.rotation.z = sin(progress * 56.0) * (1.0 - unlock) * 0.017
	var fade := smoothstep(0.30, 0.60, progress) * (1.0 - smoothstep(0.64, 1.0, progress))
	lamp.light_energy = fade * (1.35 if special else 0.8)
	lamp.light_color = accent
	if progress >= RELEASE_PROGRESS and cue_phase < 2:
		cue_phase = 2
		if progress < 1.0:
			sparks.restart()
			sparks.emitting = true
			_play_cue(cues[1])
	elif progress > 0.0 and cue_phase == 0:
		cue_phase = 1
		_play_cue(cues[0])


func _play_cue(stream: AudioStreamWAV) -> void:
	voice.stream = stream
	voice.pitch_scale = 1.05 if special else 0.91
	voice.play()


static func make_cue(release: bool) -> AudioStreamWAV:
	var rate := 22050
	var frames := roundi(rate * (0.255 if release else 0.12))
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 827 if release else 413
	for frame in frames:
		var t := float(frame) / rate
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 86.0) * 0.42
		var metal := (sin(TAU * 227.0 * t) + 0.42 * sin(TAU * 484.0 * t)) * exp(-t * 18.0) * 0.26
		var tail := sin(TAU * (690.0 - t * 850.0) * t) * exp(-t * 24.0) * 0.18 if release else 0.0
		pcm.encode_s16(frame * 2, int(clampf(click + metal + tail, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = pcm
	return stream
