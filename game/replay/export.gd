extends RefCounted
## A separate native movie-writer pass keeps the live room responsive and the
## output deterministic. No external program, OS capture or microphone is used.
const Clip=preload("res://replay/clip.gd")
const DIR="user://highlights"
const FLAG="--render-highlight"
const MAX_BYTES=1024*1024*3
var name_text=""
var pid=-1
var last_video=""

static func directory() -> String:
	return ProjectSettings.globalize_path(DIR)

static func cache(stem: String) -> String:
	return DIR.path_join(stem+".cache")

static func video(stem: String) -> String:
	return DIR.path_join(stem+".avi")

static func receipt(stem: String) -> String:
	return DIR.path_join(stem+".done")

static func is_movie() -> bool:
	var args=OS.get_cmdline_user_args()
	return args.size()==3 and args[0]==FLAG

func begin(reel,prefs: Dictionary) -> String:
	if pid!=-1 or reel.clip.is_empty():
		return ""
	var folder=directory()
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		return "Could not create the local highlights folder."
	var unique=Crypto.new().generate_random_bytes(5).hex_encode()
	name_text="CP-"+Time.get_datetime_string_from_system(false).replace(":","-")+"-"+unique
	var file=FileAccess.open(cache(name_text),FileAccess.WRITE)
	if not file:
		return "Could not create a temporary clip."
	file.store_var({"replay":Clip.record(reel.clip),"wide":reel.wide,"tempo":reel.tempo,"motion":prefs.motion,"music":prefs.music,"fx":prefs.fx})
	file.close()
	var checksum=FileAccess.get_sha256(cache(name_text))
	var cmd=[]
	if OS.has_feature("editor"):
		cmd.append_array(["--path",ProjectSettings.globalize_path("res://")])
	cmd.append_array(["--windowed","--resolution","1280x720","--position","90,72","--disable-vsync",
		"--fixed-fps","30","--write-movie",ProjectSettings.globalize_path(video(name_text)),
		"--quit-after","450","--",FLAG,name_text,checksum])
	pid=OS.create_process(OS.get_executable_path(),cmd)
	if pid<0:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cache(name_text)))
		pid=-1
		return "The video export window could not open."
	return ""

func load_pass() -> Dictionary:
	if not is_movie():
		return {}
	var args=OS.get_cmdline_user_args()
	var stem=args[1]
	if stem.length()>48 or not stem.begins_with("CP-") or not stem.replace("-","").is_valid_ascii_identifier():
		return {}
	var path=cache(stem)
	if not FileAccess.file_exists(path) or args[2].length()!=64 or args[2]!=FileAccess.get_sha256(path):
		return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>MAX_BYTES:
		return {}
	var data=file.get_var(false)
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not data is Dictionary or not data.has_all(["replay","wide","motion","music","fx","tempo"]):return {}
	if not data.wide is bool or not data.motion is bool:return {}
	for key in ["music","fx","tempo"]:
		if not data[key] is int or data[key]<0 or data[key]>(2 if key=="tempo" else 100):return {}
	data.clip=Clip.decode(data.replay)
	if data.clip.is_empty():return {}
	data.erase("replay")
	name_text=stem
	return data

func success() -> void:
	var done=FileAccess.open(receipt(name_text),FileAccess.WRITE)
	if done:
		done.store_string("complete")
		done.close()

func poll() -> String:
	if pid<0 or OS.is_process_running(pid):
		return ""
	pid=-1
	var file=FileAccess.open(video(name_text),FileAccess.READ)
	var complete=file!=null and file.get_length()>4096 and FileAccess.file_exists(receipt(name_text))
	if file:
		file.close()
	for path in [cache(name_text),receipt(name_text)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if not complete:
		return "The export did not finish. Please check available disk space."
	last_video=ProjectSettings.globalize_path(video(name_text))
	return "AVI saved to Highlights. Choose Open folder to find it."

func show_folder() -> bool:
	var path=directory()
	if DirAccess.make_dir_recursive_absolute(path)!=OK:
		return false
	return OS.shell_open(path)==OK
