extends Node

# Procedural indie game music generator
# Generates chiptune-style music using AudioStreamGenerator

var sample_rate := 44100.0
var playback: AudioStreamGeneratorPlayback

# Music parameters
var bpm := 95.0
var samples_per_beat: int
var current_sample := 0

# Oscillator phases
var melody_phase := 0.0
var bass_phase := 0.0
var arp_phase := 0.0
var kick_phase := 0.0
var hihat_phase := 0.0

# Pentatonic scale frequencies (C major pentatonic, multiple octaves)
var scale: Array[float] = [
	261.63, 293.66, 329.63, 392.00, 440.00,  # C4, D4, E4, G4, A4
	523.25, 587.33, 659.25, 784.00, 880.00,  # C5, D5, E5, G5, A5
]

var bass_notes: Array[float] = [
	65.41, 73.42, 82.41, 98.00,  # C2, D2, E2, G2
]

# Current musical state
var melody_note_index := 0
var bass_note_index := 0
var arp_index := 0
var beat_counter := 0
var bar_counter := 0

# Pattern data (indices into scale array)
var melody_pattern: Array[int] = [0, 2, 4, 5, 4, 2, 3, 1]
var bass_pattern: Array[int] = [0, 0, 2, 3]
var arp_pattern: Array[int] = [0, 2, 4, 7, 4, 2]

# Envelope states
var melody_env := 0.0
var bass_env := 0.0
var kick_env := 0.0
var hihat_env := 0.0

# Volume controls
var master_volume := 0.4
var melody_volume := 0.25
var bass_volume := 0.35
var arp_volume := 0.15
var kick_volume := 0.4
var hihat_volume := 0.08

# Audio nodes
@onready var music_player: AudioStreamPlayer

func _ready() -> void:
	samples_per_beat = int(sample_rate * 60.0 / bpm)
	_setup_audio()
	# Start with a slight delay for smoother startup
	await get_tree().create_timer(0.5).timeout
	_start_music()

func _setup_audio() -> void:
	music_player = AudioStreamPlayer.new()
	add_child(music_player)

	var generator := AudioStreamGenerator.new()
	generator.mix_rate = sample_rate
	generator.buffer_length = 0.1
	music_player.stream = generator
	music_player.volume_db = linear_to_db(master_volume)

func _start_music() -> void:
	music_player.play()
	playback = music_player.get_stream_playback()

func _process(_delta: float) -> void:
	if playback == null:
		return
	_fill_buffer()

func _fill_buffer() -> void:
	var frames_available := playback.get_frames_available()

	for i in range(frames_available):
		var sample := _generate_sample()
		playback.push_frame(Vector2(sample, sample))
		current_sample += 1

		# Check for beat boundaries
		if current_sample % samples_per_beat == 0:
			_on_beat()

func _generate_sample() -> float:
	var t := current_sample / sample_rate
	var beat_progress := float(current_sample % samples_per_beat) / samples_per_beat

	var output := 0.0

	# Melody (square wave with soft attack)
	output += _generate_melody(t, beat_progress)

	# Bass (triangle wave)
	output += _generate_bass(t, beat_progress)

	# Arpeggio (pulse wave, plays on off-beats)
	output += _generate_arpeggio(t, beat_progress)

	# Kick drum (on beats 1 and 3)
	output += _generate_kick(beat_progress)

	# Hi-hat (on off-beats)
	output += _generate_hihat(beat_progress)

	# Soft clipping for warmth
	output = tanh(output * 1.2)

	return output

func _generate_melody(t: float, beat_progress: float) -> float:
	var freq := scale[melody_pattern[melody_note_index % melody_pattern.size()]]

	# Envelope: quick attack, sustain, release at end of beat
	if beat_progress < 0.05:
		melody_env = beat_progress / 0.05
	elif beat_progress > 0.7:
		melody_env = (1.0 - beat_progress) / 0.3
	else:
		melody_env = 1.0

	# Square wave with slight pulse width modulation
	melody_phase += freq / sample_rate
	var pulse_width := 0.5 + 0.1 * sin(t * 2.0)
	var square := 1.0 if fmod(melody_phase, 1.0) < pulse_width else -1.0

	# Add slight vibrato
	var vibrato := sin(t * 5.0) * 0.02
	melody_phase += vibrato * freq / sample_rate

	return square * melody_env * melody_volume

func _generate_bass(t: float, beat_progress: float) -> float:
	var freq := bass_notes[bass_pattern[bass_note_index % bass_pattern.size()]]

	# Bass envelope: punchy attack
	if beat_progress < 0.02:
		bass_env = beat_progress / 0.02
	elif beat_progress < 0.5:
		bass_env = 1.0 - (beat_progress - 0.02) * 0.3
	else:
		bass_env = 0.7 - (beat_progress - 0.5) * 0.5

	bass_env = maxf(bass_env, 0.0)

	# Triangle wave for warm bass
	bass_phase += freq / sample_rate
	var tri: float = abs(fmod(bass_phase, 1.0) * 4.0 - 2.0) - 1.0

	return tri * bass_env * bass_volume

func _generate_arpeggio(t: float, beat_progress: float) -> float:
	# Arpeggio plays 4 notes per beat
	var arp_beat := fmod(beat_progress * 4.0, 1.0)
	var current_arp := int(beat_progress * 4.0) % arp_pattern.size()

	var freq := scale[arp_pattern[(arp_index + current_arp) % arp_pattern.size()]]

	# Short plucky envelope
	var arp_env: float = maxf(0.0, 1.0 - arp_beat * 3.0)
	arp_env = arp_env * arp_env  # Square for snappier decay

	# Pulse wave
	arp_phase += freq / sample_rate
	var pulse := 1.0 if fmod(arp_phase, 1.0) < 0.25 else -1.0

	return pulse * arp_env * arp_volume

func _generate_kick(beat_progress: float) -> float:
	# Only on beats 0 and 2 (1 and 3 in musical terms)
	var in_kick_beat := (beat_counter % 2) == 0
	if not in_kick_beat:
		return 0.0

	# Kick: pitch sweep down + noise burst
	kick_env = maxf(0.0, 1.0 - beat_progress * 8.0)

	var kick_freq := 150.0 * (1.0 - beat_progress * 0.8) + 40.0
	kick_phase += kick_freq / sample_rate
	var kick_osc := sin(kick_phase * TAU)

	# Add some punch with a noise transient
	var noise: float = (randf() * 2.0 - 1.0) * maxf(0.0, 1.0 - beat_progress * 20.0)

	return (kick_osc + noise * 0.3) * kick_env * kick_volume

func _generate_hihat(beat_progress: float) -> float:
	# Hi-hat on off-beats (beats 1 and 3, which are indices 1 and 3)
	var in_hihat_beat := (beat_counter % 2) == 1
	if not in_hihat_beat:
		return 0.0

	# Very short noise burst
	hihat_env = maxf(0.0, 1.0 - beat_progress * 15.0)
	hihat_env = hihat_env * hihat_env

	# Filtered noise
	var noise := randf() * 2.0 - 1.0
	hihat_phase += 8000.0 / sample_rate
	var filter := sin(hihat_phase * TAU)

	return noise * filter * hihat_env * hihat_volume

func _on_beat() -> void:
	beat_counter += 1

	# Advance melody every beat
	melody_note_index = (melody_note_index + 1) % melody_pattern.size()

	# Advance bass every 2 beats
	if beat_counter % 2 == 0:
		bass_note_index = (bass_note_index + 1) % bass_pattern.size()

	# Advance arpeggio pattern every bar (4 beats)
	if beat_counter % 4 == 0:
		arp_index = (arp_index + 1) % arp_pattern.size()
		bar_counter += 1

		# Every 4 bars, maybe change the melody pattern slightly
		if bar_counter % 4 == 0:
			_vary_melody()

func _vary_melody() -> void:
	# Subtle variation to keep it interesting
	var variation := randi() % 4
	match variation:
		0:
			melody_pattern.assign([0, 2, 4, 5, 4, 2, 3, 1])  # Original
		1:
			melody_pattern.assign([4, 5, 7, 5, 4, 2, 0, 2])  # Higher variation
		2:
			melody_pattern.assign([0, 1, 2, 4, 2, 1, 3, 0])  # Stepwise
		3:
			melody_pattern.assign([5, 4, 2, 0, 2, 4, 5, 7])  # Descending then ascending

# Public API for game integration
func set_intensity(value: float) -> void:
	# 0.0 = calm, 1.0 = intense
	value = clampf(value, 0.0, 1.0)
	bpm = lerpf(85.0, 120.0, value)
	samples_per_beat = int(sample_rate * 60.0 / bpm)
	kick_volume = lerpf(0.3, 0.5, value)
	arp_volume = lerpf(0.1, 0.25, value)

func fade_out(duration: float = 2.0) -> void:
	var tween := create_tween()
	tween.tween_property(music_player, "volume_db", -80.0, duration)
	tween.tween_callback(music_player.stop)

func fade_in(duration: float = 1.0) -> void:
	music_player.volume_db = -80.0
	if not music_player.playing:
		_start_music()
	var tween := create_tween()
	tween.tween_property(music_player, "volume_db", linear_to_db(master_volume), duration)
