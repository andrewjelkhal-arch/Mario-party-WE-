extends SceneTree
const Booth=preload("res://booth.gd")
const Match=preload("res://core/match.gd")
var failures=0
var checks=0

func _initialize() -> void:
	call_deferred("run")

func check(pass_check: bool,why: String) -> void:
	checks+=1
	if not pass_check:
		failures+=1
		printerr(why)

func run():
	var mic=Booth.new()
	root.add_child(mic)
	mic.settings({"voice":0,"subtitles":true})
	for key in mic.COPY:
		var clip=mic.clips[key]
		check(clip is AudioStreamWAV and clip.get_length()>0.93 and clip.get_length()<2.26,"intact clip "+key)
		check(mic.say(key,0.0,0.0) and mic.subtitle==mic.COPY[key],"caption "+key)
		check(not mic.playing,"silent captions "+key)
		mic.advance(8.0,true)
		check(mic.subtitle!="","hold captions on pause")
		mic.advance(4.0,false)
		check(mic.subtitle=="","expire captions")
	check(not mic.say("unknown",0),"no path from network data")
	mic.reset()
	var g=Match.new()
	g.start(4,true,4,33)
	mic.cue(g.s)
	check(mic.key=="welcome","first roll")
	check(not mic.say("cut",4),"gap between takes")
	mic.advance(7.0,false)
	mic.cycle(["cut","temp"],2.0)
	check(mic.key=="cut","first variant")
	mic.advance(65.0,false)
	mic.cycle(["cut","temp"],2.0)
	check(mic.key=="temp","next variant")
	g._finale(2)
	g._brief()
	mic.cue(g.s)
	g._stage("live",g.s.arena.duration)
	g.s.arena.t=g.s.arena.duration*0.5
	g.s.arena.swap=true
	mic.advance(7,false)
	mic.action(g.s)
	check(mic.key=="swap","warn paired drivers")
	var count=mic.count
	mic.advance(19,false)
	mic.action(g.s)
	check(mic.count==count,"only one swap call")
	mic.cue({})
	mic.replay=true
	check(not mic.say("welcome",0.0,0.0),"no new speech in a replay")
	mic.reset()
	mic.settings({"voice":0,"subtitles":false})
	check(not mic.say("welcome",0.0,0.0) and not mic.playing and mic.subtitle=="","mute both")
	mic.queue_free()
	print("Announcer ",checks," checks, ",failures," failures")
	if failures==0: print("PASS booth")
	quit(int(failures>0))
