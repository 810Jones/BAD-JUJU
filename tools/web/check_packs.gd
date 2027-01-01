extends SceneTree
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not ProjectSettings.load_resource_pack(args[0]):
		quit(1)
		return
	var expected:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	for name in expected:
		if FileAccess.get_sha256("res://"+name)!=expected[name]:
			printerr("FAIL ",name)
			quit(2)
			return
	print("PASS Godot read ",expected.size()," resources in ",args[0])
	quit()
