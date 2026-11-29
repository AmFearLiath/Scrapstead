extends SceneTree
## Headless test runner.
##   godot --headless --path . -s res://tests/run_tests.gd [-- --filter=<text>]
## Runs every suite in tests/unit and tests/integration and exits with code 1
## if any check failed.

const SUITE_DIRECTORIES: PackedStringArray = ["res://tests/unit", "res://tests/integration"]

var _filter: String = ""
var _error_logger := ScriptErrorLogger.new()


## Counts script errors (not engine errors that tests provoke on purpose).
class ScriptErrorLogger extends Logger:
	var script_errors: PackedStringArray = []
	var _mutex := Mutex.new()

	func _log_error(function: String, file: String, line: int, _code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_SCRIPT:
			_mutex.lock()
			script_errors.append("%s (%s:%d %s)" % [rationale, file.get_file(), line, function])
			_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	OS.add_logger(_error_logger)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--filter="):
			_filter = argument.trim_prefix("--filter=")
	_run.call_deferred()


func _run() -> void:
	# Isolate tests from the player's real save game and settings.
	var save_service: Node = root.get_node("SaveService")
	save_service.save_directory = "user://test_run/saves"
	save_service.settings_directory = "user://test_run"
	root.get_node("GameSession").intro_enabled = false
	var total: int = 0
	var failed: int = 0
	var skipped: int = 0
	var report: PackedStringArray = []
	for directory: String in SUITE_DIRECTORIES:
		for file_name: String in _list_suites(directory):
			var script: GDScript = load(directory.path_join(file_name)) as GDScript
			if script == null or not script.can_instantiate():
				# A suite that does not compile must fail the run, not hang it.
				total += 1
				failed += 1
				report.append("%s: suite does not compile" % file_name)
				print("[FAIL] %s (does not compile)" % file_name)
				continue
			var suite: TestSuite = script.new()
			suite.tree = self
			for method: Dictionary in suite.get_method_list():
				var method_name: String = method["name"]
				if not method_name.begins_with("test_"):
					continue
				var label: String = "%s::%s" % [file_name.get_basename(), method_name]
				if not _filter.is_empty() and not label.contains(_filter):
					continue
				total += 1
				var failures_before: int = suite.failures.size()
				_error_logger.script_errors.clear()
				suite._current_test = label
				await suite.before_each()
				await suite.call(method_name)
				await suite.after_each()
				for script_error: String in _error_logger.script_errors:
					suite.failures.append("%s: script error: %s" % [label, script_error])
				var passed: bool = suite.failures.size() == failures_before
				if not passed:
					failed += 1
				elif suite.skipped.has(label):
					skipped += 1
					print("[SKIP] %s (%s)" % [label, suite.skipped[label]])
					continue
				print("[%s] %s" % ["PASS" if passed else "FAIL", label])
			for failure: String in suite.failures:
				report.append(failure)
	print("")
	for line: String in report:
		print("  FAILURE ", line)
	print("Tests: %d, passed: %d, failed: %d%s" % [total, total - failed - skipped, failed,
		", skipped: %d" % skipped if skipped > 0 else ""])
	quit(1 if failed > 0 or total == 0 else 0)


func _list_suites(directory: String) -> PackedStringArray:
	var files: PackedStringArray = []
	# In an exported package scripts are listed as .gd.remap or .gdc; the
	# runner also checks exported builds (docs/windows-build.md).
	for file_name: String in DirAccess.get_files_at(directory):
		var script_name: String = file_name.trim_suffix(".remap")
		if script_name.ends_with(".gdc"):
			script_name = script_name.trim_suffix(".gdc") + ".gd"
		if script_name.ends_with(".gd") and not files.has(script_name):
			files.append(script_name)
	files.sort()
	return files
