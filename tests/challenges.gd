extends "res://../tests/app.gd"
## Drive the local challenge through the same keyboard, menu and fixed
## physics path as the game. Only inspect state between input events.
const Paths=preload("res://../tests/trial_paths.gd")
const Drills=preload("res://../tests/drills.gd")
const Steps=[6,6,6,8,6,6,6,6,6,6,6,11]
const Still={"dir":Vector2.ZERO,"a":false,"b":false}

func controls(move: Dictionary) -> void:
	var d=move.dir
	var wants=[d.x< -0.25,d.x>0.25,d.y< -0.25,d.y>0.25,move.a,move.b]
	for n in 6:
		var code=app.pad.KEYS[n]
		if wants[n]!=app.pad.held.get(code,false):key(code,wants[n])

func step(n: int=1) -> void:
	for _tick in n:
		app._physics_process(C.TICK)
		frames+=1

func finger(id: String) -> void:
	for card in app.ui.cards:
		if card.id!=id:continue
		var e=InputEventScreenTouch.new()
		e.index=0
		e.position=card.rect.get_center()
		e.pressed=true
		app._input(e)
		e.pressed=false
		app._input(e)
		return
	expect(false,"touch target "+id)

func _drill_progress() -> void:
	mouse("drill0")
	await draw()
	expect(app.room.training() and not app.room.couch_handoffs(),"solo drill")
	for part in 3:
		var d=app.room.state.drill
		expect(d.part==part and d.earned==part and d.state=="intro","remember cleared drill "+str(part))
		if part==1:
			mouse("drill_again")
			await draw()
			expect(app.room.state.drill.part==0 and app.practice_book.drills[0]==1,"rehearsal preserves progress")
			mouse("drill_back")
			await draw()
			mouse("drill0")
			await draw()
			d=app.room.state.drill
		mouse("drill_go")
		step(2)
		for tick in 400:
			if app.room.state.phase!="live":break
			controls(Drills.solution(0,part,tick))
			step()
		controls(Still)
		await draw()
		expect(d.earned==part+1 and app.practice_book.drills[0]==part+1,"drill score "+str(d))
		mouse("drill_back")
		await draw()
		expect(app.locals==2 and app.devices==[-2,-1],"restore after drill")
		mouse("drill0")
		await draw()
	expect(app.room.state.drill.part==0,"completed set reopens at start")
	mouse("drill_back")
	await draw()

func _paused() -> void:
	var s=app.room.state
	step(40)
	var remaining=s.timer
	tap(KEY_ESCAPE)
	await draw()
	validate_menu()
	step(200)
	expect(s.timer==remaining,"clock holds")
	mouse("controls")
	await draw()
	expect(not app.ui.cards.any(func(x):return x.id=="lineup"),"no tampering with opponents")
	tap(KEY_ESCAPE)
	await draw()
	mouse("trial_retry")
	await draw()
	expect(app.room.state.phase=="brief" and app.trial.id==0 and app.trial.value==0 and not app.trial.played,"fresh retry")
	tap(KEY_ESCAPE)
	await draw()
	mouse("trial_back")
	await draw()
	expect(app.page=="challenges" and app.ui.focus=="trial_slot0" and app.trial.id==-1,"exit to highlighted course")
	expect(app.devices==[-2,-1] and app.locals==2,"restore both players")
	mouse("trial_start")
	await draw()

func _run(k: int,active: bool=true) -> void:
	var s=app.room.state
	var trial=app.trial
	expect(trial.id==k and s.phase=="brief" and s.practice==k/4,"selected challenge "+str(k))
	expect(s.contest.twist==(k%2==1) and s.contest.special==(k%4>=2) and s.duo==(k==11),"correct variation")
	expect(app.room.seats==[0] and app.room.mode=="couch" and s.seats.size()==C.TRIAL_SEATS[k],"dedicated lobby")
	expect(not app.room.assign_couch([1]) and not app.can_save(),"unchanged party settings")
	expect(app.devices==[-2] and not app.room.couch_handoffs(),"one human")
	step(45)
	await draw()
	expect(app.room.practice_skip(),"skippable")
	tap(KEY_SPACE)
	expect(s.phase=="countdown","skip using assigned key")
	await draw()
	for _i in 500:
		if s.phase=="live":break
		step()
	expect(s.phase=="live","started")
	var tick=0
	while s.phase=="live" and tick<3500:
		if active and tick%Steps[k]==0:controls(Paths.skilled(s.arena,k,tick))
		step()
		if tick in [53,1362,1847]:await draw()
		tick+=1
	controls(Still)
	await draw()
	expect(s.phase=="result" and trial.finished,"scored")
	if active:
		expect(trial.grade()==3,"keyboard gold "+str(k)+" scored "+str(trial.value))
		expect(trial.played and trial.best==trial.value and trial.before<0,"new best")
	else:expect(not trial.played and trial.grade()==0 and trial.best==trial.before,"no passive record")
	print(k," / ",trial.value," / tier ",trial.grade()," / ",tick," inputs")
	step(195)
	await draw()
	validate_menu()
	expect(s.phase=="finish" and app.ui.focus=="again","retry focused")
	expect(app.practice_book.scores[k]==trial.best and trial.finished,"score kept")

func start() -> void:
	seed(527155)
	app=Game.new()
	app.test_mode=true
	app.ui.measure=measure
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	app.locals=2
	app.devices=[-2,-1]
	app.count=6
	app.duo=true
	app.skill=0
	await draw()
	mouse("arcade")
	await draw()
	await _drill_progress()
	mouse("challenges")
	await draw()
	expect(app.page=="challenges","open challenges")
	validate_menu()
	for i in [2,1,0]:
		mouse("trial_tab"+str(i))
		await draw()
		for n in [3,2,1,0]:
			mouse("trial_slot"+str(n))
			await draw()
			expect(app.trial_choice==i*4+n and app.ui.focus=="trial_start","select a target")
	tap(KEY_SPACE)
	await draw()
	await _paused()
	for k in 12:
		app.prefs.contrast=k%2==0
		app.prefs.large=k%2==0
		await _run(k)
		if k==0:
			mouse("moments")
			await draw()
			expect(app.modal=="reel","review")
			var best=app.trial.best
			tap(KEY_ESCAPE)
			await draw()
			expect(app.trial.best==best and app.trial.before==-1 and app.trial.finished,"no regrading on return")
		if k<11:
			mouse("trial_next")
			await draw()
	expect(app.practice_book.total(3)==12,"twelve golds")
	mouse("again")
	await draw()
	await _run(11,false)
	mouse("trial_back")
	await draw()
	expect(app.ui.focus=="trial_slot3","return to crew")
	finger("trial_tab1")
	await draw()
	finger("trial_slot0")
	await draw()
	finger("trial_start")
	await draw()
	expect(app.trial.id==4,"touch navigation")
	step(45)
	await draw()
	finger("practice_ready")
	step(217)
	await draw()
	expect(app.room.state.phase=="live","touch ready")
	finger("pause")
	await draw()
	expect(app.modal=="pause","pause by touch")
	finger("trial_back")
	await draw()
	tap(KEY_ESCAPE)
	await draw()
	expect(app.page=="arcade" and app.ui.focus=="challenges","back to practice")
	expect(app.locals==2 and app.devices==[-2,-1] and app.duo and app.count==6 and app.skill==0,"party still present")
	mouse("game0")
	await draw()
	mouse("connect")
	await draw()
	expect(app.room.seats==[0,1] and not app.room.solo_trial and app.room.couch_handoffs(),"normal practice with both players")
	expect(labels>2500 and too_wide.is_empty() and too_small.is_empty(),"legible text "+str(too_wide)+" "+str(too_small))
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	print("Navigation ",checked_layouts.size()," layouts / ",total_buttons," controls")
	print("Challenges ",passed," passed / ",failed," failed / ",frames," steps / ",labels," labels")
	if not failed:print("PASS challenges")
	quit(int(failed>0))
