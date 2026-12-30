extends SceneTree

var count = 0
func _initialize() -> void:
	for dir in ["res://", "res://core", "res://arenas", "res://view", "res://network", "res://ui", "res://replay"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") and file != "check.gd":
				var script = load(dir.path_join(file))
				if not script or not script.can_instantiate():
					printerr("Failed to load ",file)
					quit(1)
					return
				count += 1
	var models=preload("res://view/table_art.gd").read()
	if models.is_empty():
		printerr("Missing or stale board geometry. Run npm run build:models on a desktop.")
		quit(1)
		return
	print("Parsed ",count," game scripts / ",models.size()," prepared meshes")
	quit(0)
