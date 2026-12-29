extends RefCounted
## The Web player has no OS movie-writer process. Use the local canvas and
## its own Web Audio output only when both are supported. The JS expression
## is fixed application code and accepts no arguments from a room or link.
const MIX_AVAILABLE="typeof GodotAudio==='object' && GodotAudio.ctx && GodotAudio.sample_driver?.getBus?.(0)?.getOutputNode?.() ? window.Party.clipFormat() : ''"
const START="typeof GodotAudio==='object' && window.Party.beginClip(GodotAudio) ? 'recording' : 'error'"
var bridge
var format_name=""
var ready=false
var busy=false
var finishing=false
var warmup=0

func prepare(web) -> void:
	if not web or bridge:return
	bridge=web
	if OS.has_feature("web"):
		var mime=JavaScriptBridge.eval(MIX_AVAILABLE,false)
		if mime in ["WEBM","MP4"]:format_name="WebM" if mime=="WEBM" else "MP4"

func arm() -> bool:
	if not bridge or format_name=="" or busy:return false
	clear()
	busy=true
	# Render clean frames before starting. These frames remove all controls
	# and replace the previous camera, including on slow WebGL devices.
	warmup=4
	return true

func clear() -> void:
	if bridge and (busy or ready):bridge.clearClip()
	busy=false
	ready=false
	finishing=false
	warmup=0

func start() -> bool:
	warmup-=1
	if warmup>0:return true
	if JavaScriptBridge.eval(START,false)=="recording":return true
	clear()
	return false

func finish() -> void:
	if finishing:return
	finishing=true
	bridge.finishClip()

func update(progress: float) -> String:
	var status=bridge.tickClip(progress)
	if status=="recording":return ""
	if status=="ready":
		ready=true
		busy=false
		finishing=false
		return "Download before changing clips, speed or camera."
	clear()
	if status=="cancelled":return "Export cancelled. Keep this tab visible and at the same size."
	return "Recording stopped. Try again or use the desktop game."
