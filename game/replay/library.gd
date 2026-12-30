extends RefCounted
## Temporary viewer state. The match's own reel must survive closing the
## viewer, returning to a live room and losing the connection during review.
const Shelf=preload("res://replay/shelf.gd")
var shelf=Shelf.new()
var source=[]
var panel=""
var stopped=false
var active=false

func count(recent: Array) -> int:
	return recent.size()+shelf.entries.size()-recent.reduce(func(n,c):return n+int(shelf.has(c)),0)

func begin(reel) -> void:
	if active:return
	active=true
	panel=""
	source=reel.collection
	reel.collection=shelf.library(source)

func close(reel) -> void:
	if active:reel.collection=source
	panel=""
	source=[]
	active=false

func _show(app,menu: String) -> void:
	var drive=app.reel
	panel=menu
	stopped=drive.paused
	drive.paused=true
	drive.dragging=false
	app.message_time=0.0
	app._focus("play_cut"+str(drive.selected) if panel=="browse" else "stay_cut")

func resume(app) -> void:
	app.reel.paused=stopped
	app._focus("browse_cut" if panel=="browse" else "keep_cut")
	panel=""

func _remove(app) -> void:
	var drive=app.reel
	var clip=drive.clip
	var removed=shelf.forget(clip)
	var note="Removed from kept replays." if removed else shelf.failure
	var all=shelf.library(source)
	panel=""
	if all.is_empty():
		app._close_reel()
	else:
		drive.collection=all
		var index=all.find_custom(func(c):return is_same(c,clip))
		if index>=0:
			drive.selected=index
			drive.paused=stopped
			app._focus("keep_cut")
			if removed:note="Removed from kept replays. Still in this match."
		else:
			app._watch(mini(drive.selected,all.size()-1))
	app.toast(note)

func action(app,id: String) -> bool:
	if not active or app.web_clip.busy:return false
	var drive=app.reel
	if not panel.is_empty():
		if id=="stay_cut" or id=="resume":
			resume(app)
		elif id=="remove_cut" and panel=="remove":
			_remove(app)
		elif id.begins_with("play_cut") and panel=="browse":
			var k=id.trim_prefix("play_cut")
			if k.is_valid_int() and int(k)>=0 and int(k)<drive.collection.size():
				panel=""
				if int(k)==drive.selected:
					drive.paused=stopped
					app._focus("replay_cut" if drive.hold>1.27 else "pause_cut")
				else:app._watch(int(k))
		return true
	if id=="keep_cut":
		if shelf.has(drive.clip):
			_show(app,"remove")
		elif not shelf.keep(drive.clip):
			if shelf.entries.size()>=Shelf.LIMIT:_show(app,"browse")
			app.toast(shelf.failure)
		else:
			app.toast("Kept on this device    /    %d of %d    /    Highlight reel"%[shelf.entries.size(),Shelf.LIMIT])
		return true
	if id=="browse_cut":
		_show(app,"browse")
		return true
	return false
