extends SceneTree
const Pad=preload("res://controls.gd")
const Haptics=preload("res://feedback.gd")
const Games=preload("res://arenas/contest.gd")
const Mix=preload("res://mix.gd")
var pass_count=0
var failed=0

func check(ok: bool,what: String) -> void:
	if ok:pass_count+=1
	else:
		printerr("FAIL ",what)
		failed+=1

func press(code: int,value: bool=true) -> InputEventKey:
	var e=InputEventKey.new()
	e.pressed=value
	e.keycode=code
	return e

func _initialize() -> void:
	var pad=preload("res://ui/keypad.gd").new()
	pad.open("",true)
	for ch in "012ABCDF789#E":pad.edit(ch)
	check(pad.ready() and pad.key()=="012ABCDF","web keys capped at eight")
	pad.edit("delete")
	check(not pad.ready() and not pad.preview(true).contains("ABC"),"correct a hidden key")
	pad.open("",false)
	for ch in "192.168.12.4#ABCD1234":pad.edit(ch)
	check(pad.ready() and pad.key()=="ABCD1234","key follows a private host address")
	pad.edit("scheme")
	check(pad.draft.begins_with("http://") and pad.ready(),"support a private browser room")
	pad.edit("scheme")
	check(pad.draft.begins_with("https://") and pad.ready(),"TLS invitation")
	pad.edit("scheme")
	check(pad.draft=="192.168.12.4#ABCD1234","back to direct")
	for bad in ["1.2.3.500#A0123456","host:0#A0123456","host:82111#A0123456","host:#A0123456","host#ABC","host:52xyz#A0123456","host#1234567P"]:
		pad.open(bad,false)
		check(not pad.ready(),"incomplete or invalid draft")
	var p=Pad.new()
	check(p.title(-2,true)=="WASD" and p.title(-1,true)=="Arrows","familiar defaults")
	for k in [KEY_ESCAPE,KEY_TAB,KEY_1,KEY_F8,KEY_F11,KEY_BRACKETLEFT,KEY_BACKSPACE,KEY_KP_ENTER,KEY_ENTER]:
		check(not p.assign(0,Pad.A,k).is_empty(),"reserved and opposite keyboard keys never bind")
	check(p.assign(0,Pad.U,KEY_Z)=="" and p.assign(0,Pad.L,KEY_Q)=="" and p.title(-2,true)=="ZQSD","logical layout change")
	var e=press(KEY_Z)
	e.physical_keycode=KEY_W
	check(p.event(e)==[-2,Pad.U] and p.sample(-2).dir==Vector2.UP,"logical press matches label")
	e.echo=true
	check(p.event(e).is_empty(),"no repeated commands")
	e.pressed=false
	p.event(e)
	check(p.sample(-2).dir==Vector2.ZERO,"release follows press")
	check(p.assign(0,Pad.B,KEY_SPACE)=="" and p.label(-2,Pad.A)=="F","swap within keyboard")
	check(p.assign(1,Pad.B,KEY_J)=="" and p.event(press(KEY_J))==[-1,Pad.B],"remap secondary")
	p.event(press(KEY_J,false))
	for i in 4:
		check(p.sample(-1).b,"short tap crosses input interval")
	check(not p.sample(-1).b and not p.sample(-2).b,"tap expires without leaking")
	check(p.event(press(KEY_KP_ENTER))==[-1,Pad.A],"numpad enter recognized")
	check(p.sample(-1).a,"held press")
	p.release()
	check(not p.sample(-1).a,"lost focus clears held and sticky input")
	for z in Pad.ZONES:
		p.deadzone=z
		check(p.filtered(Vector2.RIGHT*(z-0.5)/100.0)==Vector2.ZERO,"drift excluded")
		check(is_equal_approx(p.filtered(Vector2.UP).length(),1.0),"full analog travel")
		check(is_equal_approx(p.filtered(Vector2(1,1)).length(),1.0),"diagonal normalized")
	for invert in [true,false]:
		p.flipped=invert
		var b=InputEventJoypadButton.new()
		b.pressed=true
		b.device=7
		b.button_index=JOY_BUTTON_A
		var idx=Pad.B if invert else Pad.A
		check(p.event(b)==[7,idx] and p.button_for(idx)==JOY_BUTTON_A,"physical and held mapping agree")
	var motion=InputEventJoypadMotion.new()
	motion.device=7
	motion.axis=JOY_AXIS_LEFT_Y
	motion.axis_value=-1
	check(p.event(motion)==[7,Pad.U],"stick up")
	p.clear()
	check(p.event(motion).is_empty(),"held stick cannot select through a menu transition")
	motion.axis_value=0
	p.event(motion)
	motion.axis_value=-1
	check(p.event(motion)==[7,Pad.U],"return to neutral enables a new command")
	var copy=Pad.new()
	check(p.vibration==0,"vibration defaults off")
	p.vibration=2
	var file=ConfigFile.new()
	file.set_value("inputs","map",p.save_map())
	var loaded=ConfigFile.new()
	check(loaded.parse(file.encode_to_text())==OK and copy.load_map(loaded.get_value("inputs","map")) and copy.save_map()==p.save_map(),"preference round trip")
	var data=p.save_map()
	data["keys"][0][0]=data["keys"][1][0]
	check(not copy.load_map(data) and copy.save_map()==p.save_map(),"ignore corrupt controls atomically")
	var legacy=p.save_map()
	legacy.erase("vibration")
	check(copy.load_map(legacy) and copy.vibration==0 and copy.flipped==p.flipped,"old maps survive")
	for bad in [false,1.0,-1,3,"1",null]:
		legacy["vibration"]=bad
		check(not copy.load_map(legacy) and copy.vibration==0,"reject corrupt vibration level")
	copy.reset()
	test_feedback()
	check(p.title(-2,true)=="ZQSD" and copy.title(-2,true)=="WASD","maps never shared by reference")
	print("Input checks ",pass_count," passed, ",failed," failed")
	if failed==0:print("PASS input")
	quit(1 if failed else 0)

func test_feedback() -> void:
	var controls=Haptics.new()
	var cues=[]
	controls.motor=func(id,cue):cues.append([id,cue])
	var devices=[3,8,4,0,-1,-2]
	var local=[6,2,0,5,7,4]
	var pads=[0,3,4,8]
	for game in 3:
		var sides=[[4,1],[6,2],[3,7],[5,0]]
		var a=Games.MODES[game].make(range(8),sides,-1,647)
		var s={"epoch":game,"contest":{"proxy":5},"phase":"live","arena":a}
		controls.frame(s,local,devices,pads,2)
		check(cues.is_empty(),"no vibration on entry")
		if game==0:
			a.actors[6].hits+=1
			a.actors[2].stun=0.3
			a.actors[5].falls+=1
			for i in [7,4,1,3]:a.actors[i].stun=0.25
		elif game==1:
			a.actors[6].gold=1
			a.actors[2].boom=0.25
			a.actors[5].hits=4
		else:
			a.cars[1].cd=4.0
			a.cars[1].gcd=0.4
			for i in 8:
				check(Mix.involved(a,{"i":5,"j":1},[i])==(i in [6,2,0,5]),"crash considers actual crews")
				check(Mix.involved(a,{"i":6,"j":-1},[i])==(i in [6,2]),"barrier strike")
		a.t+=0.05
		controls.frame(s,local,devices,pads,2)
		if game!=2:
			check(cues==[[3,Haptics.POP],[8,Haptics.BUMP]],"simultaneous impacts ignore proxies, remote seats and keyboards")
		else:
			check(cues==[[3,Haptics.BOOST],[8,Haptics.TAP]],"independent drive and gunner impulses")
			a.cars[1].driver=2
			a.cars[1].gunner=6
			a.cars[1].gcd+=0.02
			a.cars[1].cd+=0.02
			a.t+=0.05
			cues.clear()
			controls.frame(s,local,devices,pads,1)
			check(cues.size()==2 and cues[0][0]==3 and cues[0][1].is_equal_approx(Haptics.TAP*Vector3(0.44,0.44,1)) and cues[1][0]==8 and cues[1][1].is_equal_approx(Haptics.BOOST*Vector3(0.44,0.44,1)),"motors follow a seat swap at reduced intensity")
		cues.clear()
		controls.frame(s,local,devices,pads,2)
		a.t+=0.05
		controls.frame(s,local,devices,pads,2)
		check(cues.is_empty(),"no repeats on identical or stale input")
		a.t+=1.2
		if game==2:a.cars[1].stun=0.22
		else:a.actors[6].stun=0.22
		controls.frame(s,local,devices,pads,2)
		check(cues.is_empty(),"no delayed events after packet loss")
		controls.stop()
		check(cues==[[3,Vector3.ZERO],[8,Vector3.ZERO]],"stop only motors that were in use")
		cues.clear()
		controls.frame(s,local,devices,pads,0)
		controls.frame(s,local,devices,[],2)
		s.phase="result"
		controls.frame(s,local,devices,pads,2)
		check(cues.is_empty() and controls.epoch==-1,"off, absent or finished")
