extends Node

# Procedural sound effects generator
# Creates retro-style game sounds using synthesis

var sample_rate := 44100.0

# Pre-generated sound buffers
var catch_sound: AudioStreamWAV
var swing_sound: AudioStreamWAV
var miss_sound: AudioStreamWAV
var powerup_sound: AudioStreamWAV
var jump_sound: AudioStreamWAV
var buzz_sound: AudioStreamWAV
var multikill_sound: AudioStreamWAV

# Audio players pool
var sfx_players: Array[AudioStreamPlayer] = []
var player_pool_size := 8
var current_player := 0

func _ready() -> void:
	_create_player_pool()
	_generate_all_sounds()

func _create_player_pool() -> void:
	for i in range(player_pool_size):
		var player := AudioStreamPlayer.new()
		player.volume_db = -6.0
		add_child(player)
		sfx_players.append(player)

func _get_next_player() -> AudioStreamPlayer:
	var player := sfx_players[current_player]
	current_player = (current_player + 1) % player_pool_size
	return player

func _generate_all_sounds() -> void:
	catch_sound = _generate_catch_sound()
	swing_sound = _generate_swing_sound()
	miss_sound = _generate_miss_sound()
	powerup_sound = _generate_powerup_sound()
	jump_sound = _generate_jump_sound()
	buzz_sound = _generate_buzz_sound()
	multikill_sound = _generate_multikill_sound()

# === SOUND GENERATORS ===

func _generate_catch_sound() -> AudioStreamWAV:
	# Happy "got it!" ascending arpeggio
	var duration := 0.25
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	var frequencies: Array[float] = [523.25, 659.25, 783.99, 1046.50]  # C5, E5, G5, C6

	for i in range(samples):
		var t := float(i) / sample_rate
		var progress := float(i) / samples

		# Determine which note we're on
		var note_index: int = mini(int(progress * frequencies.size()), frequencies.size() - 1)
		var freq: float = frequencies[note_index]

		# Square wave with envelope
		var phase := fmod(t * freq, 1.0)
		var wave := 1.0 if phase < 0.5 else -1.0

		# Quick attack, sustain, fade
		var env: float = 1.0 - progress * 0.5
		env *= minf(progress * 20.0, 1.0)  # Quick attack

		var sample_val := wave * env * 0.4
		var sample_int := int(clampf(sample_val * 32767, -32768, 32767))

		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	return _create_wav(data)

func _generate_swing_sound() -> AudioStreamWAV:
	# Whoosh sound - filtered noise sweep
	var duration := 0.15
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	var phase := 0.0

	for i in range(samples):
		var t := float(i) / sample_rate
		var progress := float(i) / samples

		# Frequency sweep down
		var freq: float = lerpf(2000.0, 200.0, progress)
		phase += freq / sample_rate

		# Noise with sine modulation for "whoosh"
		var noise := randf() * 2.0 - 1.0
		var modulator := sin(phase * TAU)
		var wave := noise * modulator

		# Envelope
		var env := sin(progress * PI)  # Bell curve

		var sample_val := wave * env * 0.3
		var sample_int := int(clampf(sample_val * 32767, -32768, 32767))

		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	return _create_wav(data)

func _generate_miss_sound() -> AudioStreamWAV:
	# Sad descending tone
	var duration := 0.2
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	var phase := 0.0

	for i in range(samples):
		var t := float(i) / sample_rate
		var progress := float(i) / samples

		# Descending pitch
		var freq: float = lerpf(400.0, 200.0, progress * progress)
		phase += freq / sample_rate

		# Triangle wave
		var wave: float = abs(fmod(phase, 1.0) * 4.0 - 2.0) - 1.0

		# Fade out envelope
		var env := 1.0 - progress

		var sample_val := wave * env * 0.3
		var sample_int := int(clampf(sample_val * 32767, -32768, 32767))

		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	return _create_wav(data)

func _generate_powerup_sound() -> AudioStreamWAV:
	# Exciting ascending sweep with harmonics
	var duration := 0.4
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	var phase1 := 0.0
	var phase2 := 0.0

	for i in range(samples):
		var t := float(i) / sample_rate
		var progress := float(i) / samples

		# Ascending frequency
		var freq: float = lerpf(200.0, 1200.0, progress * progress)
		phase1 += freq / sample_rate
		phase2 += (freq * 1.5) / sample_rate  # Fifth harmonic

		# Two square waves layered
		var wave1 := 1.0 if fmod(phase1, 1.0) < 0.5 else -1.0
		var wave2 := 1.0 if fmod(phase2, 1.0) < 0.3 else -1.0
		var wave := wave1 * 0.6 + wave2 * 0.4

		# Envelope with sustain
		var env: float = minf(progress * 10.0, 1.0) * (1.0 - pow(progress, 3.0))

		var sample_val := wave * env * 0.35
		var sample_int := int(clampf(sample_val * 32767, -32768, 32767))

		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	return _create_wav(data)

func _generate_jump_sound() -> AudioStreamWAV:
	# Quick boing sound
	var duration := 0.12
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	var phase := 0.0

	for i in range(samples):
		var progress := float(i) / samples

		# Quick pitch rise then fall
		var freq: float
		if progress < 0.3:
			freq = lerpf(150.0, 400.0, progress / 0.3)
		else:
			freq = lerpf(400.0, 250.0, (progress - 0.3) / 0.7)

		phase += freq / sample_rate

		# Sine wave for softer sound
		var wave := sin(phase * TAU)

		# Quick decay
		var env := 1.0 - progress * progress

		var sample_val := wave * env * 0.35
		var sample_int := int(clampf(sample_val * 32767, -32768, 32767))

		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	return _create_wav(data)

func _generate_buzz_sound() -> AudioStreamWAV:
	# Bug buzzing - modulated noise
	var duration := 0.1
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	var phase := 0.0

	for i in range(samples):
		var t := float(i) / sample_rate
		var progress := float(i) / samples

		# Buzzing frequency
		var freq := 120.0 + sin(t * 30.0) * 20.0
		phase += freq / sample_rate

		# Sawtooth with noise
		var saw := fmod(phase, 1.0) * 2.0 - 1.0
		var noise := (randf() * 2.0 - 1.0) * 0.3
		var wave := saw + noise

		# Envelope
		var env := sin(progress * PI)

		var sample_val := wave * env * 0.2
		var sample_int := int(clampf(sample_val * 32767, -32768, 32767))

		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	return _create_wav(data)

func _generate_multikill_sound() -> AudioStreamWAV:
	# Epic double/multi kill sound - dramatic chord with rising pitch
	var duration := 0.5
	var samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)

	var phase1 := 0.0
	var phase2 := 0.0
	var phase3 := 0.0

	for i in range(samples):
		var t := float(i) / sample_rate
		var progress := float(i) / samples

		# Power chord frequencies that rise
		var base_freq: float = lerpf(220.0, 440.0, progress * progress)
		var freq2: float = base_freq * 1.5  # Fifth
		var freq3: float = base_freq * 2.0  # Octave

		phase1 += base_freq / sample_rate
		phase2 += freq2 / sample_rate
		phase3 += freq3 / sample_rate

		# Layered square waves for that crunchy retro feel
		var wave1 := 1.0 if fmod(phase1, 1.0) < 0.5 else -1.0
		var wave2 := 1.0 if fmod(phase2, 1.0) < 0.4 else -1.0
		var wave3 := 1.0 if fmod(phase3, 1.0) < 0.3 else -1.0

		var wave := wave1 * 0.5 + wave2 * 0.3 + wave3 * 0.2

		# Add some noise punch at the start
		var noise: float = (randf() * 2.0 - 1.0) * maxf(0.0, 1.0 - progress * 8.0) * 0.3

		# Envelope: punch then sustain then fade
		var env: float
		if progress < 0.05:
			env = progress / 0.05
		elif progress < 0.3:
			env = 1.0
		else:
			env = 1.0 - (progress - 0.3) / 0.7

		var sample_val := (wave + noise) * env * 0.4
		var sample_int := int(clampf(sample_val * 32767, -32768, 32767))

		data[i * 2] = sample_int & 0xFF
		data[i * 2 + 1] = (sample_int >> 8) & 0xFF

	return _create_wav(data)

func _create_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(sample_rate)
	wav.stereo = false
	wav.data = data
	return wav

# === PUBLIC API ===

func play_catch() -> void:
	var player := _get_next_player()
	player.stream = catch_sound
	player.pitch_scale = randf_range(0.95, 1.05)
	player.play()

func play_swing() -> void:
	var player := _get_next_player()
	player.stream = swing_sound
	player.pitch_scale = randf_range(0.9, 1.1)
	player.play()

func play_miss() -> void:
	var player := _get_next_player()
	player.stream = miss_sound
	player.pitch_scale = randf_range(0.95, 1.05)
	player.play()

func play_powerup() -> void:
	var player := _get_next_player()
	player.stream = powerup_sound
	player.pitch_scale = 1.0
	player.play()

func play_jump() -> void:
	var player := _get_next_player()
	player.stream = jump_sound
	player.pitch_scale = randf_range(0.9, 1.1)
	player.play()

func play_buzz() -> void:
	var player := _get_next_player()
	player.stream = buzz_sound
	player.pitch_scale = randf_range(0.8, 1.2)
	player.volume_db = -12.0
	player.play()

func play_multikill(kill_count: int = 2) -> void:
	var player := _get_next_player()
	player.stream = multikill_sound
	# Higher pitch for more kills
	player.pitch_scale = 1.0 + (kill_count - 2) * 0.1
	player.volume_db = 0.0
	player.play()
