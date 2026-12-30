extends SceneTree
## Generate on a real graphics backend. The headless dummy device has
## no mesh data. This asset contains arrays, no scripts or scene nodes.
const Compiled=preload("res://view/table_art.gd")
const Board=preload("res://view/board.gd")
const C=Board.C
const Parts=Board.MeshPart

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("Use the desktop Godot editor build with a graphics device.")
		quit(2)
		return
	for i in C.MAX_PLAYERS:
		var actor=Board.Actor.new()
		actor.build(i,true)
		actor.free()
	for d in C.DISTRICTS.size():
		for level in range(-1,C.MAX_LEVEL+1):Board.Districts.penthouse(d,level)
	var die=Board.Dice.new()
	die.make_die()
	die.free()
	var town=Board.Landmarks.new()
	town.build([])
	town.free()
	for paint in Board.CABS:
		var root_node=Node3D.new()
		Parts.join(Board.City.cab(root_node,paint),"cab"+paint)
		root_node.free()
	var city=Parts.cache.duplicate()
	# Ten trestle sections and the pick, lane, vault and warning meshes.
	# They are independent of the competitor, route and number of cameras.
	var tunnel=preload("res://view/tunnel.gd").new()
	tunnel.setup(16.0/9.0)
	tunnel._vault()
	tunnel.free()
	var garage=Node3D.new()
	for i in C.MAX_PLAYERS:
		for rig in [false,true]:
			preload("res://view/track.gd").car_model(garage,{"crew":[i],"rig":rig})
	for van in [false,true]:
		var obstacle=preload("res://view/roadblock.gd").new()
		var prop={"cd":0.0,"p":Vector2.ZERO}
		if van:prop.offset=0.0
		obstacle.setup(prop)
		obstacle.free()
	garage.free()
	var target=Compiled.FILE
	var pack=Resource.new()
	pack.set_meta("format",Compiled.VERSION)
	pack.set_meta("inputs",Compiled.stamps())
	pack.set_meta("parts",Parts.cache.duplicate())
	pack.set_meta("arenas",Parts.cache.keys().filter(func(key):return not city.has(key)))
	var verify="--compare" in OS.get_cmdline_user_args()
	if not verify and ResourceSaver.save(pack,target,ResourceSaver.FLAG_COMPRESS)!=OK:
		printerr("Could not save table geometry.")
		quit(1)
		return
	var library=Compiled.read()
	if library.size()!=Parts.cache.size():
		printerr("Incomplete geometry library.")
		quit(1)
		return
	for k in Parts.cache:
		if not library.has(k) or Parts.cache[k].surface_get_arrays(0)!=library[k].surface_get_arrays(0):
			printerr("Stored mesh differs for ",k)
			quit(1)
			return
	print("Verified ",library.size()," meshes / ",FileAccess.get_file_as_bytes(target).size()," bytes.")
	quit()
