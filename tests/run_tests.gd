extends WhiteTestRunner
## Test runner: godot --headless --path . res://tests/run_tests.tscn [-- --min-checks=N]


func _run() -> void:
	await preload("res://tests/rules_tests.gd").new().run(check, self)
	await preload("res://tests/solver_tests.gd").new().run(check, self)
	await preload("res://tests/pool_tests.gd").new().run(check, self)
	await preload("res://tests/ui_tests.gd").new().run(check, self)
	await preload("res://tests/independent_tests.gd").new().run(check, self)
	await preload("res://tests/ios_tests.gd").new().run(check, self)
	await preload("res://tests/test_art.gd").new().run(check, self)
	await preload("res://tests/android_tests.gd").new().run(check, self)
