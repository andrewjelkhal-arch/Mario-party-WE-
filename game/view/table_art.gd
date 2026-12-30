extends RefCounted
## Same meshes as the live builders, saved once so joining a room doesn't
## have to walk every vertex in the cast, die, city, mine and garage.
const Pieces=preload("res://view/rigid_mesh.gd")
const C=preload("res://core/config.gd")
const CABS=preload("res://view/board.gd").CABS
const FILE="res://assets/first_table.res"
const INPUTS=["actor","tailor","die","city","landmarks","districts","sculpt","rigid_mesh","gallery","tunnel","treasure","track","roadblock"]
const Mine=preload("res://arenas/mine.gd")
const VERSION=2

static func stamps() -> Dictionary:
	var src={"version":VERSION,"districts":str(C.DISTRICTS).sha256_text(),"height":C.MAX_LEVEL,"cast":C.MAX_PLAYERS,"cabs":CABS,
		"stride":Mine.STRIDE,"lanes":Mine.WIDTH,"colors":C.INK}
	for key in INPUTS:
		var text=FileAccess.get_file_as_string("res://view/"+key+".gd")
		src[key]=text.replace("\r\n","\n").sha256_text()
	return src

static func read() -> Dictionary:
	if not ResourceLoader.exists(FILE):return {}
	var art=ResourceLoader.load(FILE)
	if art==null or art.get_meta("format",0)!=VERSION:return {}
	# The editor can still work with changed sources before a rebuild.
	# Packaged games validate the dependencies during export.
	if OS.has_feature("editor") and art.get_meta("inputs",{})!=stamps():return {}
	var shapes=art.get_meta("parts",{})
	if not shapes is Dictionary or shapes.is_empty():return {}
	for k in shapes:
		if not shapes[k] is ArrayMesh:return {}
	return shapes

static func prepare() -> bool:
	var table=read()
	if table.is_empty():return false
	Pieces.cache.merge(table)
	return true
