extends SceneTree
const Book=preload("res://core/practice_book.gd")
const Trial=Book.Trial
const C=Trial.C
var failures=0
var checked=0
var folder="user://test-practice-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]

func check(ok: bool,note: String):
	checked+=1
	if ok:return
	if failures<5:printerr("FAIL ",note)
	failures+=1

func record(b,k: int,score: int,played: bool=true):
	var run=Trial.new()
	run.begin(k)
	run.value=score
	run.played=played
	b.finish(run)
	check(run.finished and run.best==b.scores[k],"record matches saved best")
	var n=b.generation
	b.finish(run)
	check(b.generation==n,"finish only once")
	return run

func new_book():
	var b=Book.new()
	b.setup(folder)
	return b

func storage():
	var b=new_book()
	check(b.total()==0 and b.scores.count(-1)==Trial.COUNT,"no trophies on first open")
	for k in Trial.COUNT:
		var marks=C.TRIAL_TARGETS[k]
		var key=Trial.TITLES[k]
		var serial=b.generation
		record(b,k,marks[2],false)
		check(b.generation==serial and b.scores[k]==-1,"no record without participation")
		for i in 3:
			var threshold=marks[i]
			check(Trial.medal(k,threshold-1)==i,"previous tier "+key)
			check(Trial.medal(k,threshold)==i+1,"correct tier "+key)
			var old=b.scores[k]
			var run=record(b,k,threshold)
			check(not b.failed and b.generation==serial+i+1,"write tier "+str(i)+" "+key)
			check(run.before==old and run.best==threshold,"personal improvement")
			var c=new_book()
			check(c.scores==b.scores and c.drills==b.drills,"read tier "+key)
			record(b,k,threshold-1)
			check(b.scores[k]==threshold and b.generation==c.generation,"lower score kept out")
		check(b.total(3)==k+1,"gold count")
	var c=new_book()
	for i in 3:
		for j in range(1,4):
			b.advance_drill(i,j)
			b.advance_drill(i,j-1)
			check(new_book().drills[i]==j,"keep drill progress")
	c.advance_drill(0,1)
	check(new_book().drills==[3,3,3],"an older session retains newer progress")
	c=new_book()
	var path=c._path(c.generation)
	var prior=FileAccess.open(path,FileAccess.READ)
	var text=prior.get_as_text()
	prior.close()
	var value=JSON.parse_string(text)
	check(value.keys().size()==4 and Book.valid(value),"only public integers in practice records")
	for malformed in [null,[],{},{"scores":[0.4]},0,false,"test",{"format":1,"serial":0,"scores":[],"drills":[]}]:
		check(not Book.valid(malformed),"reject invalid document")
	for field in ["scores","drills"]:
		var keep=value[field][0]
		for invalid in [-2,6.5,true,{},null,999999,"0"]:
			value[field][0]=invalid
			check(not Book.valid(value),"malformed field "+field)
		value[field][0]=keep
	for bad in ["corrupt","{}".repeat(1000)]:
		var f=FileAccess.open(path,FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		var backup=new_book()
		check(backup.damaged and backup.total(3)==Trial.COUNT,"recover penultimate copy")
	var nowhere=Book.new()
	nowhere.setup(folder.path_join("unavailable"))
	record(nowhere,0,4)
	check(nowhere.failed and nowhere.scores[0]==4 and "save" in nowhere.note(),"read-only fallback")
	var ephemeral=Book.new()
	record(ephemeral,0,2)
	check(not ephemeral.failed and ephemeral.scores[0]==2 and new_book().scores[0]!=2,"session only")
	DirAccess.remove_absolute(c._path(0))
	DirAccess.remove_absolute(c._path(1))
	DirAccess.remove_absolute(folder)

func grading():
	var run=Trial.new()
	var p={"score":0,"finish":-1,"boom":0.0,"gold":0}
	var car={"dist":0.0,"stun":0.0,"stamps":0,"hits":0}
	var a={"t":0.0,"actors":{0:p},"cars":[car],"duration":C.DURATION[1]}
	run.begin(3)
	for j in 10:
		a.t+=0.5
		if j!=5:p.score+=1
		run.advance(a)
		run.advance(a)
	check(run.value==5 and run.chain==4,"half-second gap in the ring")
	run.begin(4)
	for i in range(0,Trial.Mine.ROWS+1):
		a.t+=0.2
		p.score=i
		run.advance(a)
		check(run.value==i and Trial.medal(4,i)<=1,"wall before exit")
	var last=run.value
	for count in range(48*60,29*60,-1):
		a.t+=C.TICK
		p.finish=count*C.TICK
		run.advance(a)
		check(run.value>last,"faster beats slower")
		check(Trial.medal(4,run.value)==(3 if count<=37*60 else 2),"time threshold")
		last=run.value
	p.finish=-1
	run.begin(5)
	for j in Trial.Mine.GATES:
		a.t+=0.8
		p.score=j+1
		p.boom=0.0 if j==12 else 0.36
		run.advance(a)
	check(run.value==4,"open doors excluded")
	run.begin(7)
	p.score=Trial.Mine.ROWS
	p.finish=35.0
	p.gold=Trial.Mine.ROW_GOLD*p.score+Trial.Mine.SEAM_BONUS*9+Trial.Mine.EXIT_BONUS
	a.t+=C.TICK
	run.advance(a)
	check(run.value==9,"ignore exit and row gold")
	run.begin(9)
	for q in [[1.747,0.0],[1.8,0.32],[2.71,0.0]]:
		a.t+=C.TICK
		car.dist=q[0]
		car.stun=q[1]
		run.advance(a)
	check(run.value==1747 and run.chain==910,"remember best clean drive")
	run.begin(11)
	car.stamps=16
	car.hits=7
	a.t+=C.TICK
	run.advance(a)
	check(run.value==7,"one delivery per pair")

func _initialize():
	if DirAccess.make_dir_absolute(folder)!=OK:
		printerr("Could not create private test folder")
		quit(1)
		return
	grading()
	storage()
	if failures:printerr("FAIL practice book ",failures)
	else:print("PASS practice book / ",checked," checks")
	quit(int(failures>0))
