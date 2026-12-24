extends SceneTree
## Runs the tests in DIRS and exits with code 1 if anything fails.

const DIRS: Array[String] = ["res://tests/unit", "res://tests/ui"]

var _logger: ErrorCounter = ErrorCounter.new()
var _total: int = 0
var _failed: int = 0


func _initialize() -> void:
	OS.add_logger(_logger)
	# Test profile and run in their own folder, never in the player's.
	Main.data_dir = "user://tests"
	DirAccess.make_dir_recursive_absolute(Main.data_dir)
	for file_name: String in DirAccess.get_files_at(Main.data_dir):
		DirAccess.remove_absolute(Main.data_dir.path_join(file_name))
	# UI tests need the scene tree already running.
	await process_frame
	for dir_path: String in DIRS:
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.begins_with("test_") and file_name.ends_with(".gd"):
				await _run_file(dir_path.path_join(file_name))
	print("\n%d tests, %d failures" % [_total, _failed])
	OS.remove_logger(_logger)
	quit(1 if _failed > 0 or _total == 0 else 0)


func _run_file(path: String) -> void:
	var script: GDScript = load(path) as GDScript
	if script == null or not script.can_instantiate():
		print("FAIL   %s: does not compile" % path.get_file())
		_total += 1
		_failed += 1
		return
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_"):
			await _run_test(script, method_name, path.get_file().get_basename())


func _run_test(script: GDScript, method_name: String, file_label: String) -> void:
	_total += 1
	var errors_before: int = _logger.count
	var test: TestCase = script.new() as TestCase
	test.tree = self
	await test.call(method_name)
	if _logger.count > errors_before:
		test.failures.append("Godot logged errors during the test")
	if test.checks == 0:
		test.failures.append("the test checks nothing")
	if test.failures.is_empty():
		print("ok     %s.%s" % [file_label, method_name])
		return
	_failed += 1
	print("FAIL   %s.%s" % [file_label, method_name])
	for failure: String in test.failures:
		print("       - %s" % failure)
