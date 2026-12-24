class_name Fx
extends CanvasLayer
## Full-screen effects and sound. There is a single instance, in Main; the
## static calls do nothing if it does not exist, as in the tests.

const SOUND_DIR: String = "res://assets/audio"
const VOICES: int = 8

## Without animations, the UI resolves every action at once.
static var animations: bool = true
static var muted: bool = false
## Effects volume in dB, from the options.
static var _effects_db: float = 0.0
static var _current: Fx

var _material: ShaderMaterial = ShaderMaterial.new()
var _players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _ambient: AudioStreamPlayer = AudioStreamPlayer.new()
var _ambient_track: String = ""


func _ready() -> void:
	_current = self
	layer = 50
	_material.shader = load("res://ui/fx/screen.gdshader") as Shader
	# A parameter with no initial value cannot be animated.
	for parameter: String in ["madness", "eyelids", "desaturate", "interference"]:
		_material.set_shader_parameter(parameter, 0.0)
	_material.set_shader_parameter("tint", Color(0, 0, 0, 0))
	var rect: ColorRect = ColorRect.new()
	rect.material = _material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(voice)
		_players.append(voice)
	add_child(_ambient)
	_play_ambient("ambient")
	set_muted(muted)
	apply_settings()


func _exit_tree() -> void:
	if _current == self:
		_current = null


static func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, value)


static func apply_settings() -> void:
	_effects_db = Settings.volume_db(Settings.effects_volume)
	if _current == null:
		return
	_current._ambient.volume_db = -14.0 + Settings.volume_db(Settings.ambient_volume)
	_current._material.set_shader_parameter("madness_scale", 0.35 if Settings.reduce_motion else 1.0)


## Changes the background loop: "ambient" (zone 1 and menus), "ambient_2",
## "ambient_3" or "ambient_boss". The old loop fades out and the new one in.
static func ambient(track: String) -> void:
	if _current == null or _current._ambient_track == track:
		return
	var player: AudioStreamPlayer = _current._ambient
	var target_db: float = player.volume_db
	var fade: Tween = _current.create_tween()
	fade.tween_property(player, "volume_db", -60.0, 0.8)
	fade.tween_callback(func() -> void:
		_current._play_ambient(track)
		player.volume_db = -60.0)
	fade.tween_property(player, "volume_db", target_db, 1.2)


func _play_ambient(track: String) -> void:
	var stream: AudioStreamWAV = load(SOUND_DIR.path_join(track + ".wav")) as AudioStreamWAV
	if stream == null:
		return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = floori(stream.get_length() * stream.mix_rate)
	_ambient_track = track
	_ambient.stream = stream
	_ambient.play()


static func sound(sound_name: String, volume_db: float = -4.0) -> void:
	if _current == null:
		return
	var voice: AudioStreamPlayer = _current._players[_current._next_voice]
	_current._next_voice = (_current._next_voice + 1) % VOICES
	voice.stream = load(SOUND_DIR.path_join(sound_name + ".wav")) as AudioStream
	voice.volume_db = volume_db + _effects_db
	if _effects_db <= -79.0:
		return
	# Slight variation so repeated sounds do not get tiring.
	voice.pitch_scale = randf_range(0.94, 1.06)
	voice.play()


## Distortion from 0 to 4 by madness level.
static func set_madness(level: int) -> void:
	if _current != null:
		_current.create_tween().tween_property(
				_current._material, "shader_parameter/madness", level / 4.0, 0.8)


static func flash(color: Color, strength: float = 0.4, seconds: float = 0.35) -> void:
	if _current == null or not animations:
		return
	# No flashes: just a soft, slow tint.
	if Settings.reduce_motion:
		strength *= 0.25
		seconds *= 1.6
	var from: Color = Color(color, strength)
	_current._material.set_shader_parameter("tint", from)
	_current.create_tween().tween_property(
			_current._material, "shader_parameter/tint", Color(color, 0.0), seconds)


## Signal lost: the colour drains and the image fills with interference that calms down.
static func signal_lost() -> void:
	if _current == null or not animations:
		return
	sound("static", -2.0)
	var strength: float = 0.35 if Settings.reduce_motion else 1.0
	var tween: Tween = _current.create_tween().set_parallel()
	tween.tween_property(_current._material, "shader_parameter/desaturate", 0.85, 0.6)
	_current._material.set_shader_parameter("interference", strength)
	tween.tween_property(_current._material, "shader_parameter/interference", 0.12 * strength, 1.4) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Signal back: normal colour and no interference.
static func clear_signal() -> void:
	if _current == null:
		return
	_current._material.set_shader_parameter("desaturate", 0.0)
	_current._material.set_shader_parameter("interference", 0.0)


## Victory: a warm flash and an instant of slow motion.
static func triumph(big: bool = false) -> void:
	if _current == null or not animations:
		return
	flash(Color(1.0, 0.92, 0.7), 0.55 if big else 0.3, 0.6)
	if Settings.reduce_motion:
		return
	Engine.time_scale = 0.25 if big else 0.5
	_current.get_tree().create_timer(0.45 if big else 0.25, true, false, true).timeout.connect(
			func() -> void: Engine.time_scale = 1.0)


## Blink: the eyelids close and open.
static func blink() -> void:
	if _current == null or not animations:
		return
	sound("blink", 2.0)
	if Settings.reduce_motion:
		flash(Color.BLACK, 0.8, 0.5)
		return
	var tween: Tween = _current.create_tween()
	tween.tween_property(_current._material, "shader_parameter/eyelids", 1.0, 0.13)
	tween.tween_interval(0.16)
	tween.tween_property(_current._material, "shader_parameter/eyelids", 0.0, 0.2)


static func shake(target: Control, strength: float) -> void:
	if not animations or Settings.reduce_motion or not target.is_inside_tree():
		return
	var tween: Tween = target.create_tween()
	for i: int in 6:
		var offset: Vector2 = Vector2.from_angle(randf() * TAU) * strength * (1.0 - i / 6.0)
		tween.tween_property(target, "position", offset, 0.035)
	tween.tween_property(target, "position", Vector2.ZERO, 0.04)


## Splash at a point on the screen.
static func splash(parent: Control, at: Vector2, color: Color, amount: int = 22) -> void:
	if not animations:
		return
	if Settings.reduce_motion:
		amount = maxi(4, amount / 3)
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.position = at - parent.global_position
	particles.z_index = 4
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = amount
	particles.lifetime = 0.7
	particles.direction = Vector2.UP
	particles.spread = 110.0
	particles.initial_velocity_min = 90.0
	particles.initial_velocity_max = 330.0
	particles.gravity = Vector2(0, 750)
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 7.0
	particles.color = color
	parent.add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)
