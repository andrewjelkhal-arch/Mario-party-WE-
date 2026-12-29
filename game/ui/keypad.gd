extends RefCounted
## This draft never initiates a connection. Use the regular Join button
## after returning to the room screen and checking local seats.
const C=preload("res://core/config.gd")
const DIGITS="123A456B789C0DEF"
const SCHEMES=["","http://","https://"]
var draft=""
var browser=false

func open(text: String,web: bool) -> void:
	browser=web
	draft=text.strip_edges()

func close() -> void:
	draft=""

func scheme() -> String:
	for prefix in SCHEMES.slice(1):
		if draft.begins_with(prefix):return prefix
	return ""

func key_only() -> bool:
	return browser or draft.contains("#")

func key() -> String:
	return draft.get_slice("#",1) if draft.contains("#") else draft if browser else ""

func ready() -> bool:
	if key().length()!=8 or not key().is_valid_hex_number(false):return false
	if browser:return true
	var address=draft.get_slice("#",0).trim_prefix(scheme()).trim_suffix("/")
	if address.is_empty():return false
	var host=address.get_slice(":",0)
	if host.is_empty() or host.contains(" "):return false
	if host.replace(".","").is_valid_int() and not host.is_valid_ip_address():return false
	if address.contains(":"):
		var port=address.get_slice(":",1)
		if address.count(":")!=1 or not port.is_valid_int() or int(port)<1 or int(port)>65535:return false
	return true

func edit(action: String) -> void:
	if action=="delete":
		draft=draft.left(-1)
	elif action=="clear":
		draft=""
	elif action=="scheme" and not browser:
		var prefix=scheme()
		draft=SCHEMES[(SCHEMES.find(prefix)+1)%SCHEMES.size()]+draft.trim_prefix(prefix)
	elif action.length()==1 and draft.length()<160:
		if key_only():
			if key().length()<8 and action in DIGITS:draft+=action
		elif action=="#" and draft!=scheme():draft+=action
		elif action==":" and not draft.trim_prefix(scheme()).contains(":"):draft+=action
		elif action=="." or action in DIGITS:draft+=action

func hint() -> String:
	if key_only():
		if ready():return "Ready. Return to Join Room to check your seats."
		if key().length()<8:return "Room key    •    %d of 8 characters"%key().length()
		return "Check the room key." if browser else "Check the address, port and room key."
	if scheme()!="":return "Add the server address and port, then # and the key."
	return "Enter an IP, then # and the key. The default port is %d."%C.NET_PORT

func preview(mask: bool) -> String:
	if draft.is_empty():return "Room key" if browser else "Address#Key"
	return "Private invitation" if mask else draft
