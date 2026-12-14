extends SceneTree
## Two phones on one Wi-Fi (scripts/net.gd): runs the game twice on this computer, one hosts and one joins
## (tests/net_side.gd), and passes on what each of them saw.
##   <godot console exe> --headless --path . --script res://tests/test_net.gd


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("user://net_test")
	for f in DirAccess.get_files_at("user://net_test"):
		DirAccess.remove_absolute("user://net_test/" + f)
	var base := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/net_side.gd", "--"]
	var guest := OS.create_process(OS.get_executable_path(), base + ["join"])
	OS.execute(OS.get_executable_path(), base + ["host"])
	for i in 200:
		if not OS.is_process_running(guest):
			break
		OS.delay_msec(200)
	var both := ""
	for side in ["host", "join"]:
		both += FileAccess.get_file_as_string("user://net_test/%s.log" % side)
	var failed := 0
	for line in both.split("\n", false):
		print(line)
		failed += int(line.begins_with("FAIL"))
	if not FileAccess.file_exists("user://net_test/host_done") or not FileAccess.file_exists("user://net_test/join_done"):
		failed += 1
		print("FAIL  a phone did not finish")
	print("ALL PASSED" if failed == 0 else "%d FAILED" % failed)
	quit(1 if failed else 0)
