extends "res://../tests/show.gd"
## Exercise touch through the main input path, including the camera shift,
## label boundaries, real modal buttons and the same deeds as a mouse.
var failures=0
var checks=0

func check(ok: bool,what: String) -> void:
	checks+=1
	if not ok:
		if failures<42:printerr("FAIL ",what)
		failures+=1

func _initialize() -> void:
	call_deferred("run")

func tap(p: Vector2) -> void:
	var e=InputEventScreenTouch.new()
	e.index=3
	e.position=p
	e.pressed=true
	app._input(e)
	e.pressed=false
	app._input(e)

func frame() -> void:
	await process_frame
	await process_frame

func button(id: String,minimum: int=80) -> Vector2:
	for c in app.ui.cards:
		if c.id==id:
			var r=c.rect
			check(minf(r.size.x,r.size.y)>=minimum and app.ui.ALL.encloses(r),"%s bounds %s"%[id,r])
			check(app.ui.point_id(r.get_center())==id,"focus "+id)
			return r.get_center()
	check(false,"missing "+id+" on "+app.page)
	return Vector2(-10,-10)

func parcels(touch: bool) -> void:
	var stage=app.stage
	var lens=app.inspection
	check(stage.touch_board==touch and lens.in_board,"board camera")
	var s=app.room.state
	var before=s.duplicate(true)
	var start=stage.camera.position
	for j in C.SPACES:
		var center=stage.projected(stage.points[j]+Vector3.UP*0.62)
		for p in [center,center+Vector2(14,0),center-Vector2(14,0),center+Vector2(0,14),center-Vector2(0,14)]:
			lens.pinned=-1
			tap(p)
			check(lens.pinned==j,"lot %d at %s → %d"%[j,p,lens.pinned])
		if j%8!=4:
			check(lens.plates.has(j),"visible plate "+str(j))
			var box=lens.plates[j]
			for x in [box.position.x+1,box.end.x-1]:
				for y in [box.position.y+1,box.end.y-1]:
					lens.pinned=-1
					tap(Vector2(x,y))
					check(lens.pinned==j,"corner %d at %s → %d"%[j,Vector2(x,y),lens.pinned])
			var plate=stage.projected(stage.points[j]+Vector3.UP*0.56).round()+Vector2(0,16)
			for offset in [Vector2.ZERO,Vector2(15,7),Vector2(-15,7)]:
				lens.pinned=-1
				tap(plate+offset)
				check(lens.pinned==j,"plate %d at %s → %d"%[j,plate+offset,lens.pinned])
		tap(center)
		check(lens.pinned==-1,"second tap closes lot "+str(j))
	check(before==s and stage.camera.position==start,"inspection never spends or moves")
	lens.pinned=-1

func orbit() -> void:
	# Let the camera settle on each side of the island, then tap the
	# actual price text rounded to landscape-phone physical pixels.
	var s=app.room.state
	var stage=app.stage
	var lens=app.inspection
	for n in C.SPACES:
		s.seats[s.turn].pos=n
		for step in 32:stage.refresh(s,float(n)+step/32.0,1.0/32)
		await frame()
		for j in lens.plates:
			var r=lens.plates[j]
			check(Rect2(0,97,1092,656).encloses(r),"plate clear of controls "+str(j))
			for k in lens.plates:
				if j<k:check(not r.intersects(lens.plates[k]),"price overlap %d/%d"%[j,k])
			var p=r.get_center().snapped(Vector2(2.5,2.5))
			lens.pinned=-1
			tap(p)
			check(lens.pinned==j,"rounded plate %d → %d"%[j,lens.pinned])
		lens.pinned=-1

func run() -> void:
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	for n in [2,4,8]:
		count=n
		duo=n==4
		setup("touchstart")
		await frame()
		parcels(true)
		button("act_roll")
		button("pause")
		button("details")
		button("cheer")
		if count==8:
			await orbit()
			tap(button("cheer"))
			await frame()
			for i in 4:
				check(button("react"+str(i)).x<1096,"reaction stays outside decision")
			tap(button("cheer"))
	duo=false
	for entry in [["buy","buy","pass"],["upgrade","upgrade","pass"],["rent","challenge","pay"],["owner","cut","rig"],["permit","roll","build"]]:
		for large in [false,true]:
			setup(("easytouch" if large else "touch")+entry[0])
			await frame()
			var a=button("act_"+entry[1],88)
			var b=button("act_"+entry[2],88)
			check(b.y-a.y>=100,"separate "+entry[0])
			if entry[0]=="permit":
				tap(button("property+"))
				check(app.project_index==1,"next project")
				tap(button("property-"))
				check(app.project_index==0,"previous project")
			var phase=app.room.state.phase
			tap(a if large else b)
			check(app.room.state.phase!=phase,"act on "+entry[0]+" large "+str(large))
	setup("buy")
	await frame()
	parcels(false)
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	print("PASS touch layout / " if not failures else "FAIL touch layout / ",checks," checks • ",failures," failures")
	quit(int(failures>0))
