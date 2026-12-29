extends SceneTree
## Copy the licenses of the exact Godot build doing the export and the
## included typefaces into a human-readable text file alongside the game.
func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:
		quit(1)
		return
	var file=FileAccess.open(args[0],FileAccess.WRITE)
	if file==null:
		quit(1)
		return
	file.store_line("Capitalist Party    /    Third-party notices")
	file.store_line("")
	file.store_line("Godot Engine "+Engine.get_version_info().string)
	file.store_line(Engine.get_license_text())
	file.store_line("")
	file.store_line("Barlow and Barlow Condensed")
	file.store_line(FileAccess.get_file_as_string("res://assets/fonts/barlow-OFL.txt"))
	file.store_line("")
	file.store_line("Godot Engine dependencies")
	for library in Engine.get_copyright_info():
		file.store_line("\n"+library.name)
		for part in library.parts:
			for note in part.copyright:
				file.store_line("  "+note)
			file.store_line("  "+part.license)
	var info=Engine.get_license_info()
	for key in info:
		file.store_line("\n"+key+"\n"+info[key])
	file.close()
	quit()
