extends SceneTree
## Real render readback. Check the transparent portrait region before the UI
## composites it next to the two names and behind the center seal.
const Rivals=preload("res://view/rivals.gd")
var seen=0
var failed=0
var bounds=[Rect2(),Rect2()]
var allow=[Rect2(532,208,243,224),Rect2(826,208,243,224)]

func _initialize():
	call_deferred("start")

func inspect(frame: Image,tag: String):
	var scale=576.0/frame.get_width()
	var half=frame.get_width()/2
	for k in 2:
		var clip=frame.get_region(Rect2i(k*half,0,half,frame.get_height()))
		var used=clip.get_used_rect()
		var box=Rect2(Vector2(512+k*288,207)+Vector2(used.position)*scale,Vector2(used.size)*scale)
		bounds[k]=bounds[k].merge(box) if bounds[k].has_area() else box
		if not allow[k].encloses(box) or box.size.x<65 or box.size.y<120:
			if failed<8:printerr("FAIL ",tag," side ",k," bounds ",box)
			failed+=1

var portraits=[Rect2(),Rect2()]
var owner_frames=0
func inspect_call(frame: Image,tag: String) -> void:
	var width=frame.get_width()/2
	var scale=263.0/frame.get_height()
	for k in 2:
		var area=frame.get_region(Rect2i(k*width,0,width,frame.get_height())).get_used_rect()
		var origin=Vector2(205 if k==0 else 1395,309)-Vector2(width*scale/2,0)
		var box=Rect2(origin+Vector2(area.position)*scale,Vector2(area.size)*scale)
		portraits[k]=portraits[k].merge(box) if portraits[k].has_area() else box
		var inset=Rect2(67 if k==0 else 1262,325,271,248)
		if not inset.encloses(box) or box.size.x<78 or box.size.y<153:
			if failed<8:printerr("FAIL ",tag," side ",k," bounds ",box)
			failed+=1

func opening() -> void:
	var count=0
	var limits=Rect2()
	for low in [false,true]:
		var emblem=preload("res://view/emblem.gd").new()
		root.add_child(emblem)
		emblem.setup(low)
		for face in 6:
			for j in 20:
				emblem.present(face*emblem.PERIOD+float(j)*emblem.TOSS/18.0,false)
				await RenderingServer.frame_post_draw
				var region=emblem.get_texture().get_image().get_used_rect()
				var scale=emblem.frame.size.x/emblem.size.x
				var box=Rect2(emblem.frame.position+Vector2(region.position)*scale,Vector2(region.size)*scale)
				limits=limits.merge(box) if limits.has_area() else box
				if box.size.x<60 or box.size.y<60 or box.end.y>351 or box.intersects(Rect2(0,0,640,183)) or box.position.x<547:
					if failed<8:printerr("FAIL title die ",box)
					failed+=1
				count+=1
		emblem.present(1.5,true)
		await RenderingServer.frame_post_draw
		var pose=emblem.die.body.transform
		var source=emblem.frame
		emblem.present(17.2,true)
		if not emblem.parked or source!=emblem.frame or not pose.is_equal_approx(emblem.die.body.transform):
			printerr("FAIL reduced motion")
			failed+=1
		emblem.free()
	print("Title frames ",count," • bounds ",limits)

func start():
	await opening()
	var s={"phase":"bet","actor":1,"epoch":0,"contest":{"sides":[[0],[1]],"proxy":-1},"bets":[],"seats":[{},{}]}
	for high in [false,true]:
		var pair=Rivals.new()
		root.add_child(pair)
		pair.setup(high)
		s.phase="bet"
		for guest in 8:
			for owner in 8:
				if guest==owner:continue
				for temp in [false,true]:
					s.epoch+=1
					s.seats[0].face=guest
					s.seats[1].face=owner
					s.contest.proxy=1 if temp else -1
					s.bets=[]
					var stamp=s.epoch*0.094
					for j in 3:
						if j==1:s.bets=[{"amount":10,"pick":0},{"amount":10,"pick":1}]
						pair.update_cast(s,stamp+[0.0,0.34,0.54][j],false)
						await RenderingServer.frame_post_draw
						inspect(pair.get_texture().get_image(),"%d/%d temp=%s high=%s sample=%d"%[guest,owner,temp,high,j])
						seen+=1
		s.phase="owner"
		for face in 8:
			s.seats[1].face=face
			s.epoch+=1
			for j in 12:
				pair.update_cast(s,2.21*face+[0.0,0.08,0.16,0.26,0.39,0.55,0.68,0.95,1.38,2.02,4.85,7.6][j],j==11)
				await RenderingServer.frame_post_draw
				inspect_call(pair.get_texture().get_image(),"face %d high=%s sample=%d"%[face,high,j])
				owner_frames+=1
		pair.free()
	print("Landlord frames ",owner_frames," • bounds ",portraits)
	print("Rival frames ",seen," • bounds ",bounds," • failures ",failed)
	print("PASS rivals" if failed==0 else "FAIL rivals")
	quit(int(failed>0))
