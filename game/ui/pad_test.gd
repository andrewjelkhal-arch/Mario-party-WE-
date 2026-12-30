extends RefCounted
## Controller check. Deliberately separate from the player's action queue.
## A short press stays lit long enough to read even at low frame rates.
const BUTTONS=[JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y,
	JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]
const NAMES=["A","B","X","Y","Left","Right","Up","Down","LB","RB"]
const FLASH=185
var devices=[]
var axes={}
var held={}
var until={}
var tested={}
var current=-1

func reset(available: Array,preferred: int=-1) -> void:
	devices=available.filter(func(id):return id>=0)
	current=preferred if preferred in devices else -1 if devices.is_empty() else devices.front()
	axes.clear()
	held.clear()
	until.clear()
	tested.clear()
	for id in devices:
		axes[id]=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
		held[id]={}
		until[id]={}
		tested[id]={}

func event(e: InputEvent,deadzone: int) -> void:
	var id=e.device
	if id not in devices:return
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var xy: Vector2=axes[id]
		xy[e.axis]=clampf(e.axis_value,-1.0,1.0)
		axes[id]=xy
		if xy.length()>maxf(deadzone*.01,.55):
			current=id
			tested[id]["stick"]=true
	elif e is InputEventJoypadButton and e.button_index in BUTTONS:
		var which=e.button_index
		held[id][which]=e.pressed
		if e.pressed:
			current=id
			until[id][which]=Time.get_ticks_msec()+FLASH
			tested[id][which]=true

func lit(which: int) -> bool:
	if current<0:return false
	return held[current].get(which,false) or until[current].get(which,-1)>Time.get_ticks_msec()

func complete() -> bool:
	if current<0:return false
	var seen=tested[current]
	return seen.has(JOY_BUTTON_A) and seen.has(JOY_BUTTON_B) and (seen.has("stick") or
			seen.has(JOY_BUTTON_DPAD_UP) or seen.has(JOY_BUTTON_DPAD_DOWN) or
			seen.has(JOY_BUTTON_DPAD_LEFT) or seen.has(JOY_BUTTON_DPAD_RIGHT))

func _key(ui,k: int,at: Vector2,col: Color,r: float) -> void:
	var down=lit(BUTTONS[k])
	var used=current>=0 and tested[current].has(BUTTONS[k])
	ui.draw_circle(at+Vector2(0,6),r+2,ui.BLACK)
	ui.draw_circle(at,r,col if down else ui.TILE)
	ui.draw_arc(at,r,0,TAU,42,ui.WHITE if down else col if used else ui.STROKE,4 if used else 2,true)
	ui.text(NAMES[k],at.x-r+4,at.y,r*2-8,30 if k<4 else 20,ui.BLACK if down else col,ui.BOLD,ui.M)

func draw(ui) -> void:
	var app=ui.app
	var input=app.editing
	var live=current>=0
	ui.bg("Test controller","INPUT SETTINGS",false)
	ui.button("test_done",Rect2(1270,48,255,62),"Done",true,true,24,ui.GOLD)
	ui.lift(Rect2(65,216,924,522))
	ui.lift(Rect2(1016,216,510,522))
	var title="No controller yet"
	if live:
		title=app.device_name(current)
		if title.strip_edges().ends_with("/"):title=app.device_name(current,true)
	ui.text(title,103,273,556,29,ui.WHITE,ui.BOLD)
	ui.banner("%d CONNECTED"%devices.size(),716,273,229,ui.COOL if live else ui.SILVER)
	ui.stroke(Vector2(102,317),Vector2(945,317),ui.STROKE)
	# The inner disk shows actual stick travel below the selected dead zone.
	var center=Vector2(244,495)
	var xy=axes.get(current,Vector2.ZERO).limit_length()
	var deflection=input.filtered(xy)
	ui.draw_circle(center,111,ui.BLACK)
	ui.draw_arc(center,111,0,TAU,96,ui.STROKE,3,true)
	ui.stroke(center+Vector2(-102,0),center+Vector2(102,0),ui.TILE)
	ui.stroke(center+Vector2(0,-102),center+Vector2(0,102),ui.TILE)
	ui.draw_circle(center,0.95*input.deadzone,ui.TOP)
	ui.draw_circle(center+95.0*xy,16,ui.COOL if deflection!=Vector2.ZERO else ui.SILVER)
	ui.text("Left stick",104,660,280,23,ui.WHITE,ui.BOLD,ui.M)
	ui.text("%d%% power"%roundi(deflection.length()*100),104,694,280,20,ui.SILVER,ui.BODY,ui.M)
	for k in 4:
		var d=[Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP][k]
		_key(ui,k,Vector2(813,495)+d*82,[ui.COOL,ui.HOT,ui.BLUE,ui.GOLD][k],40)
		_key(ui,4+k,Vector2(530,495)+input.DIRS[k]*74,ui.WHITE,36)
	_key(ui,8,Vector2(382,369),ui.SILVER,32)
	_key(ui,9,Vector2(671,369),ui.SILVER,32)
	ui.text("D-pad",423,660,214,23,ui.WHITE,ui.BOLD,ui.M)
	ui.text("Move and choose",397,694,266,20,ui.SILVER,ui.BODY,ui.M)
	ui.text("Action buttons",673,660,280,23,ui.WHITE,ui.BOLD,ui.M)
	ui.text("Try A and B",673,694,280,20,ui.SILVER,ui.BODY,ui.M)
	var ok=complete()
	ui.banner("READY" if ok else "TRY IT" if live else "PAIR A CONTROLLER",1053,272,253,ui.COOL if ok else ui.GOLD)
	if live:
		ui.text("Play controls",1054,341,436,38,ui.WHITE,ui.BIG)
		var values=[input.label(current,4),input.label(current,5),"X","Y","Menu"]
		var descriptions=["Confirm or play","Back or second action","React","Mark a live highlight","Pause or join in setup"]
		for k in values.size():
			ui.text(values[k],1054,408+47*k,85,22,ui.GOLD,ui.BOLD)
			ui.text(descriptions[k],1139,408+47*k,348,22,ui.WHITE)
		ui.paragraph("Move or press a button on another pad to check it here." if ok else "Move the left stick or D-pad, then press A and B. No changes to your seat.",1054,647,427,21,ui.SILVER)
	else:
		var blocked=app.pad_blocked
		ui.text("Browser limit" if blocked else "Get connected",1054,341,430,40,ui.WHITE,ui.BIG)
		var help="Pair your controller in Bluetooth settings. Return here and press A to wake it."
		if blocked:help="This page cannot read gamepads. Use the native game or open the game over a trusted HTTPS connection."
		ui.paragraph(help,1054,403,421,25,ui.WHITE)
		ui.paragraph("Touch and keyboard controls still work here." if blocked else "For Xbox, hold the small Pair button until the logo flashes. Select the controller in Bluetooth settings.",1054,558,425,22,ui.SILVER)
	var note="Press Menu or Esc to return. Button lights show the last input."
	if app.page=="match" and app.room.mode!="couch":note="Online clocks keep running. Press Menu or Esc to return."
	ui.text(note,73,813,1454,24,ui.SILVER,ui.BODY,ui.M)
