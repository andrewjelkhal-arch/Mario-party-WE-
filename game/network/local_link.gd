extends RefCounted
## One desktop table, one local HTTP origin. Godot owns players, rules and
## connections. The child process serves matching Web assets and forwards
## only /room to a loopback WebSocket. Closing our pipe ends the listener.
const Hub=preload("res://network/hub.gd")
const STAMP="res://web/local-host.json"
const START_TIMEOUT=14.0
const CLOSE_GRACE=0.75
const MAX_REPLY=4096
var bus=Hub.new()
var started=false
var status=""
var origin=""
var picture: Texture2D
var age=0.0
var pipe: FileAccess
var process={}
var input=""
var previous=""
var serial=0

static func path() -> String:
	if OS.has_feature("web"):return ""
	var dir=OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"):dir=ProjectSettings.globalize_path("res://").path_join("../build").simplify_path()
	else:
		if OS.get_name()=="macOS":dir=dir.path_join("../../..").simplify_path()
		dir=dir.path_join("server")
	return dir.path_join("Party Link.exe" if OS.get_name()=="Windows" else "Party Link")

static func installed() -> bool:
	return not OS.has_feature("web") and FileAccess.file_exists(STAMP) and FileAccess.file_exists(path())

static func eligible(room) -> bool:
	return room.mode=="host" and not room.deliver.is_valid() and room.state.is_empty()

func _send(info: Dictionary) -> bool:
	if not pipe:return false
	pipe.store_line(JSON.stringify(info))
	return pipe.get_error()==OK

func start(room) -> bool:
	if not eligible(room) or room.web_link or not room.connected:return false
	if room.address not in room.addresses or room.address not in room.local_routes([room.address]):
		status="Select a private network first."
		return false
	status="Keep the matching server folder beside the game."
	if not installed():return false
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(STAMP))
	var exe=path()
	if not manifest is Dictionary or not manifest.get("web") is String:return false
	var digest=FileAccess.get_sha256(exe)
	if digest.is_empty() or digest!=manifest.get(OS.get_name()):return false
	status="Could not open the browser link. Desktop invites still work."
	var probe=TCPServer.new()
	if probe.listen(0,"127.0.0.1")!=OK:return false
	var port=probe.get_local_port()
	probe.stop()
	if bus.listen(port)!=OK:return false
	bus.desktop=weakref(room)
	process=OS.execute_with_pipe(exe,[],false)
	if process.is_empty():
		bus.close()
		return false
	pipe=process.stdio
	if not _send({"upstream":port,"address":room.address,"content":manifest.web}):
		_shutdown()
		return false
	room.web_link=self
	status="Opening the private link…"
	age=0.0
	return true

func invite(room) -> String:
	return origin+"/#"+room.pin if started else ""

func _refresh(room) -> bool:
	if previous==room.pin:return true
	previous=room.pin
	picture=null
	serial+=1
	return _send({"key":previous,"serial":serial})

func _handle(room,line: String) -> bool:
	var msg=JSON.parse_string(line)
	if not msg is Dictionary:return false
	match msg.get("event",""):
		"ready":
			var port=int(msg.get("port",0))
			if started or port<1024 or port>65535:return false
			origin="http://%s:%d"%[room.address,port]
			started=true
			status=""
			return _refresh(room)
		"code":
			if int(msg.get("serial",0))!=serial:return true
			var n=int(msg.get("size",0))
			var grid=msg.get("grid","")
			if not grid is String or n<21 or n>53 or n*n!=grid.length():return false
			# Include four white modules on all sides. The UI scales the
			# grid by whole texels with filtering disabled.
			var ink=Image.create_empty(n+8,n+8,false,Image.FORMAT_RGB8)
			ink.fill(Color.WHITE)
			for i in grid.length():
				if grid[i]=="1":ink.set_pixel(i%n+4,i/n+4,Color.BLACK)
			ink.resize((n+8)*12,(n+8)*12,Image.INTERPOLATE_NEAREST)
			picture=ImageTexture.create_from_image(ink)
			return true
		"files":status="The server folder does not match. Use the full game package."
		"network":status="Can’t use that network. Check the address and try again."
	return false

func tick(room,dt: float) -> void:
	age+=dt
	if not pipe or (not started and age>START_TIMEOUT):
		_lost(room)
		return
	var available=pipe.get_length()
	if available>MAX_REPLY*2:
		_lost(room)
		return
	if available>0:
		input+=pipe.get_buffer(available).get_string_from_utf8()
		var newline=input.find("\n")
		while newline>=0:
			var line=input.left(newline)
			input=input.substr(newline+1)
			if not _handle(room,line):
				_lost(room)
				return
			newline=input.find("\n")
	if input.length()>MAX_REPLY or not OS.is_process_running(process.pid):
		_lost(room)
		return
	bus.tick(dt)
	if started and not _refresh(room):_lost(room)

func _lost(room) -> void:
	room.table.notice=status if status!="" and not status.begins_with("Opening") else "Browser link stopped. Desktop players can continue."
	close(room,false)

func _shutdown() -> void:
	if bus.socket:bus.close()
	if pipe:
		pipe.close()
		pipe=null
	process={}
	input=""
	started=false
	origin=""
	previous=""
	picture=null

func guests(room) -> Array:
	var groups=[]
	for entry in room.credentials.values():
		if entry.get("via_link",false):groups.append(entry.group)
	return groups

func close(room,ending: bool=false) -> void:
	if room.web_link!=self:return
	if not ending:
		for id in room.owners.keys():
			if id<0:room._send(id,["closed"])
	if bus.socket:bus.socket.poll()
	if bus.socket and not bus.routes.is_empty() and _send({"stopping":true}):
		# No more browser entries. Keep the proxy alive only long enough
		# to deliver the close notification to existing sockets.
		room.closing.append([bus.detach(),CLOSE_GRACE,pipe])
		pipe=null
	if not ending:
		for id in room.owners.keys():
			if id<0:room._on_lost(id)
		for who in guests(room):room._release(who)
		# Copied browser links must not grant access when sharing resumes.
		if started:room._rotate_key()
	room.web_link=null
	_shutdown()
