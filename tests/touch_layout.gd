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

func invite() -> void:
	var shown=[]
	app.ui.measure=func(line,_size,_measured,_w):shown.append(line)
	setup("touchinvited")
	await frame()
	check(app.compact_invite() and app.online and app.join_masked,"touch link starts masked")
	check(app.room.mode=="off" and app.locals==1,"no automatic submission")
	check(app.ui.cards.size()==3 and shown.has("Join room"),"only back, edit and join")
	check(not shown.any(func(line):return str(line).contains(app.join_code)),"key never drawn")
	button("connect",112)
	tap(button("edit_invite"))
	await frame()
	check(not app.compact_invite() and app.page=="join" and app.join_masked,"expanded setup stays private")
	check(app.ui.cards.any(func(c):return c.id=="style"),"edit player input")
	check(not shown.any(func(line):return str(line).contains(app.join_code)),"key hidden after expansion")
	tap(button("clear",46))
	check(app.page=="join" and app.join_code.is_empty(),"clear invitation")
	app.open_invitation("bad-link")
	check(not app.compact_invite(),"malformed keys use editor")
	app.open_invitation("1234aBCd")
	await frame()
	tap(button("back"))
	check(app.page=="home" and app.join_code.is_empty() and not app.from_invite,"Back forgets the invitation")
	setup("invited")
	await frame()
	check(not app.compact_invite() and app.ui.cards.any(func(c):return c.id=="locals+"),"desktop keeps group setup")
	app.guest_only=false
	app.ui.measure=Callable()
	for n in [4,6,8]:
		count=n
		duo=n!=4
		setup("touchguest-ready")
		await frame()
		for id in ["controls","players","back","hero0-","hero0+","ready"]:button(id)
		button("cast0-",56)
		button("cast0+",56)
	duo=false

func consent() -> void:
	count=8
	for pointer in ["touch","mouse"]:
		for repaint in [false,true]:
			setup(pointer+"debt_offer")
			await frame()
			var s=app.room.state
			var initial=B.account(s,0).cash
			var offer=button("order0_4",45)
			tap(offer)
			check(app.orders.approved.has(0) and B.account(s,0).debt==0,"review before credit")
			if repaint:await frame()
			tap(offer)
			check(B.account(s,0).cash==initial and B.account(s,0).debt==0 and B.bet_of(s,0).is_empty(),"repeated "+pointer+" at the same position cannot borrow • redraw "+str(repaint))
			await frame()
			var approved=button("confirm_order0",48)
			check(approved.distance_to(offer)>100,"consent has a distinct target")
			tap(approved)
			check(B.account(s,0).debt==B.debt_due() and B.bet_of(s,0).loan,"explicit confirmation locks credit once")

func backing() -> void:
	count=8
	for pointer in ["touch","easytouch","mouse"]:
		setup(pointer+"debt_offer")
		await frame()
		var s=app.room.state
		var order=app.orders
		check(order.picks[0]==1 and s.contest.proxy==0,"temp on my side")
		tap(button("order0_4"))
		await frame()
		var old=button("confirm_order0")
		tap(button("predict0"))
		check(order.picks[0]==0 and not order.approved.has(0),"back the tenant, withdraw original approval")
		tap(old)
		check(B.bet_of(s,0).is_empty() and B.account(s,0).debt==0,"changed pick cannot submit stale confirmation")
		await frame()
		tap(button("order0_0"))
		check(order.picks[0]==1,"return to backing the temp")
		setup(pointer+"housewin")
		await frame()
		s=app.room.state
		tap(button("predict0"))
		tap(button("order0_4"))
		check(B.bet_of(s,0).get("pick")==0,"landlord may cover rent loss with an ordinary wager")

func bids() -> void:
	count=8
	for pointer in ["touch","easytouch","mouse"]:
		setup(pointer+"sale")
		await frame()
		var s=app.room.state
		var orders=app.orders
		var levels=orders.levels(s,0)
		var balance=B.account(s,0).cash
		var code="order0_"
		button(code+"5",90)
		tap(button(code+"1",90))
		check(orders.amounts[0]==levels[0]+C.SALE_STEP,"one auction step")
		await frame()
		tap(button(code+"0",90))
		for j in levels.size():
			tap(button(code+str(orders.FIRST_BID_PRESET+j),90))
			check(orders.amounts[0]==levels[j],"select price "+str(j))
		check(0 not in s.sale.ready and B.account(s,0).cash==balance,"edits cost nothing")
		tap(button(code+"4",90))
		check(0 in s.sale.ready and orders.amounts[0]==levels.back(),"seal selected price")
		setup(pointer+"market")
		await frame()
		s=app.room.state
		for k in [1,0]:
			tap(button("predict"+str(k),90))
			check(orders.picks[0]==k and s.market.picks.is_empty(),"tap low/high only edits")
			button(code+str(k),90)
		tap(button(code+"5",90))
		check(s.market.picks.get(0,-2)==-1,"skip forecast")
		setup(pointer+"rolloff")
		await frame()
		s=app.room.state
		balance=B.account(s,0).cash
		for k in [1,0,1]:
			tap(button("predict"+str(k),90))
			check(orders.picks[0]==k and not s.market.picks.has(0),"back a rival without spending")
		tap(button(code+"4",90))
		check(s.market.picks[0]==1 and B.account(s,0).cash==balance-C.PROP_COST,"lock exactly once")
		await frame()
		for card in app.ui.cards:
			check(not card.id.begins_with("predict"),"no change to a locked ticket")
		setup(pointer+"bet")
		await frame()
		s=app.room.state
		var initial=orders.amounts[0]
		tap(button(code+"2",90))
		check(orders.amounts[0]>initial and B.bet_of(s,0).is_empty(),"increase wager")
		tap(button(code+"3",90))
		check(orders.amounts[0]==initial and B.bet_of(s,0).is_empty(),"decrease wager")
		tap(button(code+"4",90))
		check(B.bet_of(s,0).get("amount")==initial,"lock wager")

func run() -> void:
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	await invite()
	await consent()
	await backing()
	await bids()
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
			if entry[0]=="owner":
				check(b.x-a.x>=750 and is_equal_approx(a.y,b.y),"owner cards side by side")
				tap(button("cheer"))
				await frame()
				check(app.ui.tray_bounds.end.y<app.ui.CALL_TOP,"reactions clear of both choices")
				for i in 4:button("react"+str(i))
				tap(button("react0"))
				await frame()
				check(app.room.state.phase=="owner" and not app.reaction_tray,"react without committing")
			else:check(b.y-a.y>=100,"separate "+entry[0])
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
