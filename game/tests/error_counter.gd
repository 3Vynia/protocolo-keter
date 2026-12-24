class_name ErrorCounter
extends Logger
## Counts the errors Godot logs: an error in a test interrupts it
## without raising an exception, and without this the test would pass.

var count: int = 0
var _mutex: Mutex = Mutex.new()


func _log_error(_function: String, _file: String, _line: int, _code: String,
		_rationale: String, _editor_notify: bool, error_type: int,
		_script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	count += 1
	_mutex.unlock()
