extends "res://../tests/touch_layout.gd"
## A permit flag belongs to exactly one deed on every side of the board.
## Selecting an alternative on the map cannot itself commit an order.

var flags=0

func press(pos: Vector2,touch: bool) -> void:
	if touch:
		tap(pos)
		return
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=pos
	e.pressed=true
	app._input(e)
	e.pressed=false
	app._input(e)

func layout(touch: bool) -> void:
	var s=app.room.state
	var stage=app.stage
	var lens=app.inspection
	var safe=Rect2(8,96,1084 if touch else 1192,657)
	for n in C.SPACES:
		s.seats[s.turn].pos=n
		for step in 16:stage.refresh(s,n+step/16.0,1.0/16)
		await frame()
		check(lens.plates.size()==28,"every label drawn")
		for j in lens.plates:
			if j%4==0:continue
			for built in [true,false]:
				var plate: Rect2=lens.plates[j]
				var mark=lens.permit_flag(stage,j,built)
				var box: Rect2=mark.area
				check(safe.encloses(box),"flag bounds "+str(j))
				check(plate.grow(7).has_point(mark.tip) and not plate.has_point(mark.tip),"leader anchored "+str(j))
				check(box.get_center().distance_to(plate.get_center())<225,"nearby flag "+str(j))
				for k in lens.plates:
					var other: Rect2=lens.plates[k]
					check(not other.grow(8).intersects(box),"flag %d covers %d at %d"%[j,k,n])
					if k==j:continue
					var nearest=Geometry2D.get_closest_point_to_segment(other.get_center(),mark.tip,box.get_center())
					check(not other.grow(5).has_point(nearest),"leader %d crosses %d at %d"%[j,k,n])
				flags+=1

func select(pointer: String,back: bool) -> void:
	setup(pointer+"traffic")
	await frame()
	var touch=pointer.contains("touch")
	var s=app.room.state
	var lens=app.inspection
	check(s.projects.size()>=3 and s.lots[s.projects.front()].owner<0,"vacancy and floors")
	var before=s.duplicate(true)
	for k in [1,2,0,2]:
		var lot=s.projects[k]
		var plate: Rect2=lens.plates[lot]
		var pos=plate.get_center() if k==2 else Vector2(plate.get_center().x,plate.position.y-9)
		press(pos.snapped(Vector2(2.5,2.5)),touch)
		await frame()
		check(app.project_index==k and lens.pinned<0,"map changes selected project "+str(k))
		check(before==s,"choosing never spends")
		press(plate.get_center(),touch)
		await frame()
		check(lens.pinned==lot and lens.popup.has_area(),"inspect selected "+str(k))
		press(lens.popup.get_center(),touch)
		await frame()
		check(lens.pinned<0 and app.project_index==k,"tap pinned card to close")
	press(lens.plates[8].get_center(),touch)
	await frame()
	check(lens.pinned==8 and app.project_index==2,"inspect unrelated tile")
	press(button("property-",38),touch)
	await frame()
	check(lens.pinned<0 and app.project_index==1,"arrow clears inspection")
	if back:
		press(lens.plates[s.projects[0]].get_center(),touch)
		await frame()
		check(app.project_index==0,"return to vacant site")
	var choice=s.projects[0 if back else 1]
	var plan=B.offer(s,s.turn,choice)
	check(before==s,"all previews are local")
	press(button("act_build",55),touch)
	await frame()
	check(s.phase=="move" and s.built==choice,"host commits only chosen deed")
	check(s.lots[choice].owner==0 and s.lots[choice].level==plan.level,"correct deed")
	check(B.account(s,0).cash==plan.left,"charge matches preview")
	for j in C.SPACES:
		if j!=choice:check(s.lots[j]==before.lots[j],"no second change")

func portfolio(touch: bool,teams: bool) -> void:
	duo=teams
	var text_seen=[]
	var pointer="easytouch" if touch else "mouse"
	app.ui.measure=func(line,size,measured,width):
		text_seen.append(line)
		check(measured<=width+1,"fit "+str(line))
		if line in ["Billboard Bay","Carbon Copy","Crown Vault","Trust Pier"]:
			check(size>=18,"deed text stays readable")
	setup(pointer+"set_permit")
	await frame()
	check("Set rent ×%d"%C.SET_MULTIPLIER in text_seen,"permit explains set rent")
	setup(pointer+"rich")
	await frame()
	var s=app.room.state
	var all=B.portfolio(s,0)
	check(all.size()==24,"all properties")
	var before=s.duplicate(true)
	for page in [0,1,2,1,0,1,2]:
		text_seen.clear()
		if app.deed_page!=page:
			press(button("deeds+" if app.deed_page<page else "deeds-"),touch)
		await frame()
		check(app.deed_page==page,"portfolio page")
		check("24 properties    /    8 full sets" in text_seen,"set count")
		check("×%d"%C.SET_MULTIPLIER in text_seen,"rent multiplier")
		for j in all.size():
			var name=C.space(all[j]).name
			check((name in text_seen)==(j/8==page),"visible deed "+name)
	text_seen.clear()
	press(button("sheet2" if teams else "sheet1",62),touch)
	await frame()
	check(app.deed_page==0 and "NO DEEDS YET" in text_seen,"empty wallet")
	text_seen.clear()
	press(button("sheet0",62),touch)
	await frame()
	check(app.deed_page==0 and "Trust Pier" in text_seen,"first page on return")
	check(before==s,"portfolio is read only")
	app.ui.measure=Callable()

func run() -> void:
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	for pointer in ["mouse","easytouch"]:
		var touch=pointer.contains("touch")
		setup(pointer+"traffic")
		await frame()
		await layout(touch)
		for back in [false,true]:await select(pointer,back)
		setup(pointer+"sendingpermit")
		await frame()
		var s=app.room.state
		check(app.room.waiting(0),"waiting for host")
		press(app.inspection.plates[s.projects[1]].get_center(),touch)
		await frame()
		check(app.project_index==0 and app.room.waiting(0),"pending lot stays locked")
	for touch in [false,true]:
		for teams in [true,false]:await portfolio(touch,teams)
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	print("PASS permit map / " if failures==0 else "FAIL permit map / ",checks," checks • ",flags," flags • ",failures," failures")
	quit(int(failures>0))
