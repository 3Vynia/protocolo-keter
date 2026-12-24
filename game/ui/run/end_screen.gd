class_name EndScreen
extends Screen
## Summary when the run ends.

var again_button: Button


func setup(run: Run, earned: int = 0, news: Array[String] = []) -> void:
	var won: bool = run.phase == Run.Phase.WON
	build("title", 0.6)
	var column: VBoxContainer = centered()
	title(Localization.text("end.won" if won else "end.lost"), column, 44,
			UiKit.HEAL if won else UiKit.BLOOD)
	var panel: PanelContainer = UiKit.panel()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(panel)
	var report: VBoxContainer = VBoxContainer.new()
	panel.add_child(report)
	for line: String in [
			Localization.text("zone.%d.name" % run.zone),
			Localization.text("end.rooms", {"count": run.rooms_cleared}),
			Localization.text("end.contained", {"count": run.contained.size()}),
			Localization.text("combat.sanity", {"sanity": run.player.sanity, "max": Player.MAX_SANITY}),
			Localization.text("ui.deck", {"count": run.deck.size()}),
			Localization.text("seed.label", {"seed": run.rng.seed_text})]:
		report.add_child(UiKit.label(line, 18))
	var points: Label = UiKit.label(Localization.text("end.points", {"points": earned}), 20, UiKit.GOLD)
	report.add_child(points)
	for unlock_name: String in news:
		report.add_child(UiKit.label(Localization.text("end.new_unlock", {"name": unlock_name}), 17, UiKit.HEAL))
	again_button = UiKit.button(Localization.text("ui.to_title"), func() -> void: done.emit())
	again_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(again_button)
	if not Fx.animations:
		return
	# The report lines arrive one by one and the clearance counts up to its number.
	stagger(report.get_children(), 0.12, 24.0)
	var count: Tween = create_tween()
	count.tween_method(func(value: float) -> void:
		points.text = Localization.text("end.points", {"points": roundi(value)}),
			0.0, float(earned), 1.0).set_delay(0.2 + report.get_child_count() * 0.12)
	count.tween_callback(Fx.sound.bind("contain", -6.0))
	var heading: Control = column.get_child(0) as Control
	heading.pivot_offset = heading.size / 2
	if won:
		Fx.triumph(true)
	if not Settings.reduce_motion:
		var glow: Tween = heading.create_tween().set_loops()
		glow.tween_property(heading, "modulate", Color(1.25, 1.2, 1.1) if won else Color(1.3, 0.8, 0.8), 1.2).set_trans(Tween.TRANS_SINE)
		glow.tween_property(heading, "modulate", Color.WHITE, 1.2).set_trans(Tween.TRANS_SINE)
