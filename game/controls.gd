extends RefCounted
## Distinct keyboard maps and arbitrary pad IDs. Events drive one-shot choices,
## held values drive the 60 Hz contests. The host only sees seat numbers.
const C=preload("res://core/config.gd")
const KEYS=[KEY_A,KEY_D,KEY_W,KEY_S,KEY_SPACE,KEY_F]
const ARROWS=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_SLASH]
const PAD=[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,
	JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_A,JOY_BUTTON_B]
const L=0
const R=1
const U=2
const D=3
const A=4
const B=5
const DIRS=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]
const ZONES=[12,17,22,27,32,37,42]
const ACTIONS=["Left","Right","Up","Down","Primary","Secondary"]
const BUTTON_KEYS=[KEY_UP,KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_ENTER,KEY_SPACE,KEY_SLASH,
	KEY_COMMA,KEY_PERIOD,KEY_SEMICOLON,KEY_MINUS,KEY_EQUAL,KEY_APOSTROPHE,KEY_BACKSLASH,
	KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN,KEY_INSERT,KEY_DELETE]
var bindings=[KEYS.duplicate(),ARROWS.duplicate()]
var deadzone=22
var flipped=false
const VIBRATION=["Off","Light","Full"]
var vibration=0
var latch={}
var sticky={}
var held={}
var digging={}

func reset() -> void:
	bindings=[KEYS.duplicate(),ARROWS.duplicate()]
	deadzone=22
	flipped=false
	vibration=0
	release()

func save_map() -> Dictionary:
	return {"keys":bindings.duplicate(true),"deadzone":deadzone,"flipped":flipped,"vibration":vibration}

func load_map(data) -> bool:
	if not data is Dictionary or not data.get("keys") is Array or data["keys"].size()!=2:return false
	if not data.get("deadzone") is int or data.deadzone not in ZONES or not data.get("flipped") is bool:return false
	var level=data.get("vibration",0)
	if not level is int or level<0 or level>=VIBRATION.size():return false
	var seen=[]
	for bank in data["keys"]:
		if not bank is Array or bank.size()!=6:return false
		for code in bank:
			if not code is int or not allowed(code) or code in seen:return false
			seen.append(code)
	bindings=data["keys"].duplicate(true)
	deadzone=data.deadzone
	flipped=data.flipped
	vibration=level
	release()
	return true

static func key_of(e: InputEventKey) -> int:
	# Logical keys follow the labels on a non-US keyboard and the binding UI.
	var key=e.keycode if e.keycode else e.physical_keycode
	return KEY_ENTER if key==KEY_KP_ENTER else key

static func allowed(key: int) -> bool:
	return (key>=KEY_A and key<=KEY_Z) or key in BUTTON_KEYS

func assign(bank: int,action: int,key: int) -> String:
	if bank<0 or bank>=bindings.size() or action<0 or action>ACTIONS.size()-1:return "Invalid binding."
	if not allowed(key):return "Use a letter, arrow, punctuation, Space or Enter."
	if key in bindings[1-bank]:return "%s is assigned to keyboard %d. Choose a different key."%[name_of(key),2-bank]
	var current=bindings[bank]
	var swap=current.find(key)
	if swap>=0:current[swap]=current[action]
	current[action]=key
	release()
	return ""

func zone(step: int) -> void:
	deadzone=ZONES[clampi(ZONES.find(deadzone)+step,0,ZONES.size()-1)]

static func name_of(key: int) -> String:
	match key:
		KEY_SLASH:return "/"
		KEY_BACKSLASH:return "\\"
		KEY_SEMICOLON:return ";"
		KEY_APOSTROPHE:return "'"
		KEY_COMMA:return ","
		KEY_PERIOD:return "."
		KEY_MINUS:return "-"
		KEY_EQUAL:return "="
		KEY_PAGEUP:return "PgUp"
		KEY_PAGEDOWN:return "PgDn"
		KEY_INSERT:return "Ins"
		KEY_DELETE:return "Del"
	return OS.get_keycode_string(key)

func label(device: int,which: int) -> String:
	if device>=0:
		return ["Left","Right","Up","Down","B" if flipped else "A","A" if flipped else "B","Stick"][which]
	if which==6:return title(device,true)
	return name_of(bindings[device+2][which])

func title(device: int,short_name: bool=false) -> String:
	if device<0:
		var keys=bindings[device+2]
		var arrows=keys.slice(0,4)==ARROWS.slice(0,4)
		var directions="Arrows" if arrows else ""
		if not arrows:
			var list=[U,L,D,R].map(func(k):return name_of(keys[k]))
			directions="".join(list)
			if directions.length()>4:
				directions="Keys "+str(device+3) if short_name else " ".join(list)
		if short_name:return directions
		var actions=[]
		for k in [A,B]:actions.append("slash" if keys[k]==KEY_SLASH else name_of(keys[k]))
		return directions+"   /   "+"   /   ".join(actions)
	var tag="Pad "+str(device+1)
	return tag if short_name else tag+"   /   "+Input.get_joy_name(device).left(19)

func buttons() -> String:
	return "East (B)   /   South (A)" if flipped else "South (A)   /   East (B)"

static func available() -> Array:
	var ids=[-2,-1]
	for i in Input.get_connected_joypads():
		ids.append(i)
	return ids

func axis(device: int) -> Vector2:
	return filtered(Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y)))

func filtered(vector: Vector2) -> Vector2:
	var minimum=deadzone/100.0
	if vector.length_squared()<=minimum*minimum:return Vector2.ZERO
	return vector.normalized()*minf(1.0,(vector.length()-minimum)/(1.0-minimum))

func button_for(action: int) -> int:
	return PAD[A+B-action] if flipped and action in [A,B] else PAD[action]

func _pulse(device: int, action: int) -> Array:
	if action>=A:
		if not sticky.has(device):
			sticky[device]=[0,0]
		# Retain a quick tap through a network send interval.
		sticky[device][action-A]=4
	return [device,action]

func clear() -> void:
	# A held stick is one menu choice until it returns to neutral.
	sticky.clear()
	digging.clear()

func move(device: int,toggle: bool) -> Dictionary:
	var input=sample(device)
	if toggle:input.a=digging.get(device,false)
	return input

func release() -> void:
	clear()
	latch.clear()
	held.clear()

func event(e: InputEvent) -> Array:
	if e is InputEventKey:
		var key=key_of(e)
		var dev=-1 if key in bindings[1] else -2
		var idx=bindings[dev+2].find(key)
		if idx>=0:
			held[key]=e.pressed
			if e.pressed and not e.echo:
				return _pulse(dev,idx)
	elif e is InputEventJoypadButton and e.pressed:
		var idx=PAD.find(e.button_index)
		if flipped and idx in [A,B]:idx=A+B-idx
		if idx>=0:
			return _pulse(e.device,idx)
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var code=e.device*10+int(e.axis)
		if absf(e.axis_value)<0.42:
			latch[code]=0
		elif absf(e.axis_value)>0.67 and latch.get(code,0)!=signf(e.axis_value):
			latch[code]=signf(e.axis_value)
			var idx=0 if e.axis==JOY_AXIS_LEFT_X else 2
			return _pulse(e.device,idx+int(e.axis_value>0.0))
	return []

func sample(device: int) -> Dictionary:
	var vec=Vector2.ZERO
	var buttons=[false,false]
	if device<0:
		var keys=bindings[device+2]
		for i in 6:
			if held.get(keys[i],false):
				if i<A:
					vec+=DIRS[i]
				else:
					buttons[i-A]=true
	else:
		vec=axis(device)
		for i in 6:
			if Input.is_joy_button_pressed(device,button_for(i)):
				if i<A:
					vec+=DIRS[i]
				else:
					buttons[i-A]=true
	if sticky.has(device):
		for i in 2:
			if sticky[device][i]>0:
				buttons[i]=true
				sticky[device][i]-=1
	return {"dir":vec.limit_length(),"a":buttons[0],"b":buttons[1]}
