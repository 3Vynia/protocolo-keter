class_name TestCase
extends RefCounted
## Base for tests. Every method that starts with "test_" is a test.

var tree: SceneTree
var checks: int = 0
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	var same: bool = typeof(actual) == typeof(expected) and actual == expected
	check(same, "%s: expected %s and got %s" % [message, expected, actual])
