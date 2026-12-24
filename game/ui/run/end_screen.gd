class_name EndScreen
extends Screen
## Summary when the run ends.

var again_button: Button


func setup(run: Run, earned: int = 0, news: Array[String] = []) -> void:
	var won: bool = run.phase == Run.Phase.WON
	build("title", 0.6)
	var column: VBoxContainer = centered(true)
	column.custom_minimum_size.x = 620
	title(Localization.text("end.won" if won else "end.lost"), column, 48, UiKit.HEAL if won else UiKit.BLOOD)
	var heading: Label = column.get_child(0) as Label
	heading.add_theme_font_override("font", UiKit.heavy_font(0.95))
	var chips: HFlowContainer = HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	column.add_child(chips)
	chips.add_child(UiKit.chip(Localization.text("character.%s.name" % run.character.id), UiKit.CONTAINER_HIGH, UiKit.TEXT, 14))
	chips.add_child(UiKit.chip(Localization.text("zone.%d.name" % run.zone), UiKit.CONTAINER_HIGH, UiKit.TEXT, 14))
	if run.threat > 0:
		chips.add_child(UiKit.chip(Localization.text("threat.chip", {"level": run.threat}), Color("ffdad5"), Color("690003"), 14))
	if not won and not run.death_cause.is_empty() and run.data.encounters.has(run.death_cause):
		var killer: EncounterDef = run.data.encounters[run.death_cause]
		var killer_name: String = Localization.text("enemy.%s.name" % killer.enemies[killer.enemies.size() - 1])
		var killed: Label = UiKit.label(Localization.text("end.killed_by", {"name": killer_name}), 18, Color("ffb4ab"))
		killed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(killed)
	var tiles: GridContainer = GridContainer.new()
	tiles.columns = 4
	tiles.add_theme_constant_override("h_separation", 10)
	tiles.add_theme_constant_override("v_separation", 10)
	column.add_child(tiles)
	for stat: Array in [[run.rooms_cleared, "end.tile_rooms", UiKit.TEXT], [run.elites_won, "end.tile_elites", Color("ffb4ab")],
			[run.contained.size(), "end.tile_contained", Color("8fd88a")], [run.deck.size(), "end.tile_deck", Color("8fc4ff")]]:
		tiles.add_child(UiKit.stat_tile(str(stat[0]), Localization.text(stat[1] as String), stat[2] as Color))
	if not run.relics.is_empty():
		var relic_row: HFlowContainer = HFlowContainer.new()
		relic_row.alignment = FlowContainer.ALIGNMENT_CENTER
		relic_row.add_theme_constant_override("h_separation", 6)
		column.add_child(relic_row)
		for relic: RelicDef in run.relics:
			relic_row.add_child(UiKit.icon(relic.id, 40, UiKit.relic_tooltip(relic)))
	var report: VBoxContainer = VBoxContainer.new()
	report.add_theme_constant_override("separation", 4)
	column.add_child(report)
	var seed_line: Label = UiKit.label(Localization.text("seed.label", {"seed": run.rng.seed_text}), 15, Color("d8c2bf"))
	seed_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	report.add_child(seed_line)
	var points: Label = UiKit.label(Localization.text("end.points", {"points": earned}), 22, UiKit.GOLD)
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	points.add_theme_font_override("font", UiKit.heavy_font(0.85))
	report.add_child(points)
	for unlock_name: String in news:
		var line: Label = UiKit.label(Localization.text("end.new_unlock", {"name": unlock_name}), 17, UiKit.HEAL)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		report.add_child(line)
	again_button = UiKit.shaped_button(Localization.text("ui.to_title"), func() -> void: done.emit(),
			UiKit.PRIMARY, UiKit.ON_PRIMARY, [999, 999, 999, 999], 56)
	again_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	again_button.custom_minimum_size.x = 280
	again_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(again_button)
	if not Fx.animations:
		return
	# The report lines arrive one by one and the clearance counts up to its number.
	stagger(tiles.get_children() + report.get_children(), 0.1, 24.0)
	var count: Tween = create_tween()
	count.tween_method(func(value: float) -> void:
		points.text = Localization.text("end.points", {"points": roundi(value)}),
			0.0, float(earned), 1.0).set_delay(0.2 + report.get_child_count() * 0.12)
	count.tween_callback(Fx.sound.bind("contain", -6.0))
	heading.pivot_offset = heading.size / 2
	if won:
		Fx.triumph(true)
	if not Settings.reduce_motion:
		var glow: Tween = heading.create_tween().set_loops()
		glow.tween_property(heading, "modulate", Color(1.25, 1.2, 1.1) if won else Color(1.3, 0.8, 0.8), 1.2).set_trans(Tween.TRANS_SINE)
		glow.tween_property(heading, "modulate", Color.WHITE, 1.2).set_trans(Tween.TRANS_SINE)
