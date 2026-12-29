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
const DEAD=0.22
var latch={}
var sticky={}
var held={}

static func label(device: int,which: int) -> String:
	var key=["A","D","W","S","Space","F","WASD"]
	if device==-1:
		key=["Left","Right","Up","Down","Enter","/","Arrows"]
	elif device>=0:
		key=["Left","Right","Up","Down","A","B","Stick"]
	return key[which]

static func title(device: int,short_name: bool=false) -> String:
	if device==-2:
		return "WASD" if short_name else "WASD   /   Space   /   F"
	if device==-1:
		return "Arrows" if short_name else "Arrows   /   Enter   /   slash"
	var tag="Pad "+str(device+1)
	return tag if short_name else tag+"   /   "+Input.get_joy_name(device).left(19)

static func available() -> Array:
	var ids=[-2,-1]
	for i in Input.get_connected_joypads():
		ids.append(i)
	return ids

static func axis(device: int) -> Vector2:
	var vector=Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
	if vector.length_squared()<DEAD*DEAD:
		return Vector2.ZERO
	return vector.normalized()*minf(1.0,(vector.length()-DEAD)/(1.0-DEAD))

func _pulse(device: int, action: int) -> Array:
	if action>=A:
		if not sticky.has(device):
			sticky[device]=[0,0]
		# Retain a quick tap through a network send interval.
		sticky[device][action-A]=4
	return [device,action]

func clear() -> void:
	sticky.clear()
	latch.clear()

func event(e: InputEvent) -> Array:
	if e is InputEventKey:
		var key=e.physical_keycode if e.physical_keycode else e.keycode
		if key==KEY_KP_ENTER:
			key=KEY_ENTER
		var dev=-1 if key in ARROWS else -2
		var idx=(KEYS if dev==-2 else ARROWS).find(key)
		if idx>=0:
			held[key]=e.pressed
			if e.pressed and not e.echo:
				return _pulse(dev,idx)
	elif e is InputEventJoypadButton and e.pressed:
		var idx=PAD.find(e.button_index)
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
		var keys=KEYS if device==-2 else ARROWS
		for i in 6:
			if held.get(keys[i],false):
				if i<A:
					vec+=DIRS[i]
				else:
					buttons[i-A]=true
	else:
		vec=axis(device)
		for i in 6:
			if Input.is_joy_button_pressed(device,PAD[i]):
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
