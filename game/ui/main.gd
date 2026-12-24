class_name Main
extends Control
## Game start-up: loads the data and shows the right screen.
##
## Options after "--": --seed=TEXT fixes the seed and --lang=en the language.

const SEED_ARG: String = "--seed="
const LANG_ARG: String = "--lang="
## Separate save folder (a name under user://), for testing without touching
## the player's own progress.
const DATA_ARG: String = "--data="
const SEED_CHARS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

## Folder for the profile and the saved run. Tests use another one so they
## never touch the player's.
static var data_dir: String = "user://"

var profile: Profile

var run: Run
var screen: Control
## Last zone whose entrance has been counted.
var _zone_told: int = 0
var _data: GameData
var _checker: UpdateChecker
## The update news card already popped up in this session.
var _news_shown: bool = false


func _ready() -> void:
	var errors: Array[String] = []
	var data_name: String = _arg_value(DATA_ARG).validate_filename()
	if not data_name.is_empty():
		data_dir = "user://".path_join(data_name)
		DirAccess.make_dir_recursive_absolute(data_dir)
	profile = Profile.open(data_dir.path_join("profile.json"))
	var language: String = _arg_value(LANG_ARG)
	Localization.setup(errors, profile.language if language.is_empty() else language)
	Fx.muted = profile.muted
	Settings.load_from(profile)
	_data = GameData.load_all(errors)
	if not errors.is_empty():
		_show_errors(errors)
		return
	add_child(Fx.new())
	Settings.apply()
	show_title()
	_greet()
	if Settings.check_updates:
		check_for_updates()


## On touch screens the emulated mouse stays where the finger lifted, so hover
## effects and tooltips would stick. Holding a finger still shows them (like a
## long press); lifting it moves the pointer away.
func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null and not touch.pressed and OS.has_feature("mobile"):
		_release_pointer.call_deferred()


func _release_pointer() -> void:
	var away: InputEventMouseMotion = InputEventMouseMotion.new()
	away.position = Vector2(-1000, -1000)
	away.global_position = away.position
	Input.parse_input_event(away)


## After an update, shows what is new in this version, once. Brand-new
## players are not shown it.
func _greet() -> void:
	var version: String = Changelog.current_version()
	if Settings.seen_version == version:
		return
	var updated: bool = not Settings.seen_version.is_empty() or profile.runs > 0
	Settings.seen_version = version
	Settings.save_to(profile)
	if not updated:
		return
	var errors: Array[String] = []
	var item: Dictionary = Changelog.load_file(errors).entry(version)
	if not item.is_empty():
		UiKit.news_dialog(screen, Localization.text("update.updated_title"), version,
				Changelog.changes(item, Localization.current()))


## Asks GitHub for a newer version (never in windowless runs, such as tests).
func check_for_updates() -> void:
	if not UpdateChecker.supported() or DisplayServer.get_name() == "headless":
		return
	if _checker == null:
		_checker = UpdateChecker.new()
		add_child(_checker)
		_checker.finished.connect(_on_update_checked)
	_checker.check()


## While a newer version exists, every time the game opens the news card pops
## up once (and the banner stays on the title screen).
func _on_update_checked() -> void:
	var title: TitleScreen = screen as TitleScreen
	if title != null and UpdateChecker.state == UpdateChecker.State.AVAILABLE:
		title.show_update(UpdateChecker.latest_version, UpdateChecker.news, UpdateChecker.download_url)
		if not _news_shown and title.find_children("NewsDialog", "", true, false).is_empty():
			_news_shown = true
			title.open_update_news()


func show_title() -> void:
	run = null
	Fx.clear_signal()
	Fx.set_madness(0)
	Fx.ambient("ambient")
	var title: TitleScreen = TitleScreen.new()
	_replace(title)
	title.setup(RunSave.exists(save_path()))
	if UpdateChecker.state == UpdateChecker.State.AVAILABLE:
		title.show_update(UpdateChecker.latest_version, UpdateChecker.news, UpdateChecker.download_url)
	title.start_pressed.connect(_show_characters)
	title.continue_pressed.connect(continue_run)
	title.records_pressed.connect(_show_records)
	title.archive_pressed.connect(_show_archive)
	title.language_changed.connect(_on_settings_changed)
	title.options_pressed.connect(open_options)


func save_path() -> String:
	return data_dir.path_join("run.json")


func _on_settings_changed() -> void:
	profile.language = Localization.choose(TranslationServer.get_locale())
	profile.muted = Fx.muted
	profile.save()
	show_title()


func _show_characters() -> void:
	var select: CharacterScreen = CharacterScreen.new()
	_replace(select)
	select.setup(_data, profile)
	select.chosen.connect(func(character_id: String) -> void:
		_on_character_chosen(character_id, select.threat, select.daily))
	select.done.connect(show_title)


func _show_records() -> void:
	var records: RecordsScreen = RecordsScreen.new()
	_replace(records)
	records.setup(_data, profile)
	records.done.connect(show_title)


## Continues the saved run. If it cannot be read, goes back to the title screen.
func continue_run() -> void:
	run = RunSave.read(_data, save_path())
	if run == null:
		RunSave.delete(save_path())
		show_title()
		return
	_zone_told = run.zone
	_show_phase()


## Whatever is in progress counts as abandoned: it goes into the history.
func _abandon_saved_run() -> void:
	var saved: Run = RunSave.read(_data, save_path())
	if saved != null:
		saved.phase = Run.Phase.LOST
		profile.record(saved)
	RunSave.delete(save_path())


func _show_archive() -> void:
	var archive: ArchiveScreen = ArchiveScreen.new()
	_replace(archive)
	archive.setup(_data, profile)
	archive.done.connect(show_title)
	archive.to_cards.connect(_show_card_library)
	archive.to_relics.connect(_show_relic_library)


func _show_card_library() -> void:
	var library: CardLibraryScreen = CardLibraryScreen.new()
	_replace(library)
	library.setup(_data, profile)
	library.done.connect(show_title)
	library.to_anomalies.connect(_show_archive)
	library.to_relics.connect(_show_relic_library)


func _show_relic_library() -> void:
	var library: RelicLibraryScreen = RelicLibraryScreen.new()
	_replace(library)
	library.setup(_data, profile)
	library.done.connect(show_title)
	library.to_cards.connect(_show_card_library)
	library.to_anomalies.connect(_show_archive)


func _on_character_chosen(character_id: String, threat: int = 0, daily: bool = false) -> void:
	var seed_text: String = _arg_value(SEED_ARG)
	if daily:
		seed_text = daily_seed()
	start_run(_random_seed() if seed_text.is_empty() else seed_text, character_id, threat)


## Seed of the daily descent: the same for every player on the same (UTC) day.
static func daily_seed() -> String:
	var today: Dictionary = Time.get_date_dict_from_system(true)
	return "DAILY-%04d%02d%02d" % [today["year"], today["month"], today["day"]]


func start_run(seed_text: String, character_id: String = "field_agent", threat: int = 0) -> void:
	Fx.clear_signal()
	_abandon_saved_run()
	run = Run.new(_data, character_id, seed_text, profile.locked_ids(_data), threat)
	_zone_told = 1
	_tell("intro", "title", _tell.bind("zone_1", "zone_1", _show_phase))


## Shows a story and then calls next.
func _tell(id: String, scene: String, next: Callable) -> void:
	var story: StoryScreen = StoryScreen.new()
	_replace(story)
	story.setup(id, scene)
	story.done.connect(func() -> void: next.call())


## Screen for the current phase of the run.
func _show_phase() -> void:
	_autosave()
	if run.phase not in [Run.Phase.WON, Run.Phase.LOST]:
		Fx.ambient("ambient" if run.zone == 1 else "ambient_%d" % run.zone)
	if run.phase == Run.Phase.MAP and run.zone != _zone_told:
		_zone_told = run.zone
		# Going down: the screen fades in from black with a dull thud.
		Fx.flash(Color.BLACK, 1.0, 1.4)
		Fx.sound("breach", -10.0)
		_tell("zone_%d" % run.zone, "zone_%d" % run.zone, _show_phase)
		return
	match run.phase:
		Run.Phase.MAP:
			var map: MapScreen = MapScreen.new()
			_replace(map)
			map.setup(run)
			map.done.connect(_on_room_entered)
		Run.Phase.COMBAT:
			_show_combat()
		Run.Phase.REWARD:
			var reward: RewardScreen = RewardScreen.new()
			_replace(reward)
			reward.setup(run)
			reward.done.connect(_show_phase)
		Run.Phase.EVENT:
			var event: EventScreen = EventScreen.new()
			_replace(event)
			event.setup(run)
			event.done.connect(_show_phase)
		Run.Phase.SHOP:
			var shop: ShopScreen = ShopScreen.new()
			_replace(shop)
			shop.setup(run)
			shop.done.connect(_show_phase)
		Run.Phase.REST:
			var rest: RestScreen = RestScreen.new()
			_replace(rest)
			rest.setup(run)
			rest.done.connect(_show_phase)
		Run.Phase.WON:
			_tell("victory", "title", _show_end)
		Run.Phase.LOST:
			_tell("defeat", "title", _show_end)


func _on_room_entered() -> void:
	# Bosses and SCPs that introduce themselves have their own story.
	if run.phase == Run.Phase.COMBAT \
			and not StoryScreen.pages_of("boss_" + run.encounter.id).is_empty():
		_tell("boss_" + run.encounter.id, _combat_scene(), _show_phase)
	else:
		_show_phase()


## SCPs that have their own cell fight in it; the rest, in the zone's corridor.
func _combat_scene() -> String:
	var arena: String = "arena_" + run.encounter.id
	return arena if UiKit.texture("scenes", arena) != null else "zone_%d" % run.zone


func _show_combat() -> void:
	var combat: Combat = run.make_combat()
	# Now we know who they face: it is recorded in the archive.
	_autosave()
	if run.encounter.kind == "boss":
		Fx.ambient("ambient_boss")
	var combat_screen: CombatScreen = CombatScreen.new()
	_replace(combat_screen)
	combat_screen.setup(combat, _data, run.character,
			Localization.text("seed.label", {"seed": run.rng.seed_text}), _combat_scene())
	combat_screen.finished.connect(func(_won: bool) -> void:
		run.finish_combat(combat)
		_show_phase())


## Saves on reaching each run screen, so coming back continues from the
## same point. When it ends, the run is recorded in the profile and deleted.
func _autosave() -> void:
	if run.phase in [Run.Phase.WON, Run.Phase.LOST]:
		return
	RunSave.write(run, save_path())
	for enemy_id: String in run.enemies_seen:
		if not profile.seen_enemies.has(enemy_id):
			profile.seen_enemies.append(enemy_id)
			profile.save()


## Options over the current screen. On closing, the screen is rebuilt so the
## texts take the new language and size; a combat carries on as it was.
func open_options() -> OptionsOverlay:
	var overlay: OptionsOverlay = OptionsOverlay.open(screen, profile)
	overlay.closed.connect(func() -> void:
		profile.save()
		if run == null:
			show_title()
		elif run.phase != Run.Phase.COMBAT:
			_show_phase())
	return overlay


## Back to the title screen; the run stays saved.
func leave_run() -> void:
	show_title()


func _show_end() -> void:
	RunSave.delete(save_path())
	var affordable_before: Array[UnlockDef] = _affordable()
	var earned: int = profile.record(run)
	var news: Array[String] = []
	for unlock: UnlockDef in _affordable():
		if not affordable_before.has(unlock):
			news.append(Localization.text(unlock.name_key()))
	var end: EndScreen = EndScreen.new()
	_replace(end)
	end.setup(run, earned, news)
	end.done.connect(show_title)


func _affordable() -> Array[UnlockDef]:
	var result: Array[UnlockDef] = []
	for unlock: UnlockDef in _data.unlocks.values():
		if profile.can_unlock(unlock):
			result.append(unlock)
	return result


func _replace(next: Control) -> void:
	if screen != null:
		screen.queue_free()
	screen = next
	add_child(next)


func _show_errors(errors: Array[String]) -> void:
	for message: String in errors:
		push_error(message)
	var message_label: Label = UiKit.label("%s:\n%s" % [
		Localization.text("error.title"), "\n".join(errors)], 16, UiKit.BLOOD)
	message_label.position = Vector2(24, 24)
	add_child(message_label)


func _arg_value(prefix: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


## The only unseeded randomness that affects the run: picking the seed itself.
func _random_seed() -> String:
	var result: String = ""
	for i: int in 8:
		result += SEED_CHARS[randi() % SEED_CHARS.length()]
	return result
