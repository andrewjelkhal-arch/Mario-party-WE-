extends SceneTree
## Offline sound check. Run with Movie Maker at 30 fps. It records all
## forty voices at maximum level and then over a representative board mix.
const Mix=preload("res://mix.gd")
const INTERVAL=90
var desk
var tags=[]
var frame=-30
var failed=0

func _initialize() -> void:
	call_deferred("setup")

func setup() -> void:
	desk=Mix.new()
	root.add_child(desk)
	desk.settings({"voice":100,"music":0,"fx":0,"subtitles":false})
	tags=desk.booth.COPY.keys()
	tags.sort()
	print("VOICES ",",".join(tags))
	# Save one quiet second to establish the mixer's clock.
	frame=-30

func _process(_dt: float) -> bool:
	if not desk:return false
	if frame>=0 and frame%INTERVAL==0:
		var index=frame/INTERVAL
		if index==tags.size():
			desk.settings({"voice":65,"music":61,"fx":80,"subtitles":true})
			desk.song(0)
			desk.booth.reset()
		elif index==tags.size()*2+1:
			print("DIALOGUE ",tags.size()*2," calls, ",failed," errors")
			desk.quiet()
			quit(int(failed!=0))
			return true
		else:
			var key=tags[index if index<tags.size() else index-tags.size()-1]
			if not desk.booth.say(key,0.0,0.0):failed+=1
	frame+=1
	return false
