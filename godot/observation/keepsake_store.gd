extends RefCounted
var path := "user://observation_keepsake.json"
var selected: Dictionary = {}
var issue := ""
var _unreadable := false

func load_selection() -> void:
	selected={}; issue=""; _unreadable=false
	if not FileAccess.file_exists(path): return
	var text := FileAccess.get_file_as_string(path)
	var parser:=JSON.new()
	var data: Variant=null
	if text.length()<65536 and parser.parse(text)==OK: data=parser.data
	if not data is Dictionary or data.get("version")!=1 or not data.get("entry") is Dictionary:
		issue="選んだ写真の記録を読めません"; _unreadable=true; return
	var entry: Dictionary=data["entry"]
	if not entry.get("photo") is String or not entry.get("note") is String or not entry.get("time") is String:
		issue="写真の記録の形式を確認してください"; _unreadable=true; return
	selected=entry

func choose(entry:Dictionary, photo_directory:String) -> bool:
	if _unreadable: return false
	var photo:=str(entry.get("photo","")).simplify_path()
	var directory:=ProjectSettings.globalize_path(photo_directory).simplify_path().trim_suffix("/")+"/"
	if not photo.begins_with(directory) or photo.get_extension().to_lower()!="png" or not FileAccess.file_exists(photo):
		issue="この写真が見つかりません。別の写真を選んでください"; return false
	var next:={"photo":photo,"note":str(entry.get("note","")).left(500),"time":str(entry.get("time","")),"context":entry.get("context",{}),"chosen_at":Time.get_datetime_string_from_system()}
	var absolute:=ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())!=OK: issue="保存先を作れません"; return false
	var file:=FileAccess.open(absolute+".tmp",FileAccess.WRITE)
	if file==null: issue="写真の選択を保存できません"; return false
	file.store_string(JSON.stringify({"version":1,"entry":next})); file.close()
	if DirAccess.rename_absolute(absolute+".tmp",absolute)!=OK: issue="写真の選択を保存できません"; return false
	selected=next; issue=""; return true
