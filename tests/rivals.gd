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

func start():
	var s={"epoch":0,"contest":{"sides":[[0],[1]],"proxy":-1},"bets":[],"seats":[{},{}]}
	for high in [false,true]:
		var pair=Rivals.new()
		root.add_child(pair)
		pair.setup(high)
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
		pair.free()
	print("Rival frames ",seen," • bounds ",bounds," • failures ",failed)
	print("PASS rivals" if failed==0 else "FAIL rivals")
	quit(int(failed>0))
