extends RefCounted
const LIMIT:=200
var entries:Array=[]
var path:="user://observation_journal.json"
var issue:=""
var _load_failed:=false
func load_entries()->void:
	entries.clear();issue="";_load_failed=false
	if not FileAccess.file_exists(path):return
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:issue="記録を読めません";_load_failed=true;return
	if file.get_length()>2000000:issue="記録が大きすぎます";_load_failed=true;return
	var parser:=JSON.new()
	if parser.parse(file.get_as_text())!=OK:issue="記録の形式を確認してください";_load_failed=true;return
	var parsed:Variant=parser.data
	if not parsed is Dictionary or parsed.get("version")!=1 or not parsed.get("entries") is Array:issue="記録の形式を確認してください";_load_failed=true;return
	for entry in parsed["entries"]:
		if entry is Dictionary and entry.get("note") is String and entry.get("photo") is String and entry.get("time") is String:
			entry["note"]=entry["note"].left(500)
			if not entry.get("context") is Dictionary:entry["context"]={}
			entries.append(entry)
	while entries.size()>LIMIT:entries.pop_front()
func add(note:String,photo:String,context:Dictionary)->bool:
	var entry:={"time":Time.get_datetime_string_from_system(),"note":note.strip_edges().left(500),"photo":photo,"context":context.duplicate(true)}
	if entry["note"].is_empty() and photo.is_empty():issue="メモを入力してください";return false
	# 読めなかった既存記録へ空の履歴を上書きしない。
	if _load_failed and FileAccess.file_exists(path):return false
	var next:=entries.duplicate(true);next.append(entry)
	while next.size()>LIMIT:next.pop_front()
	var absolute:=ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())!=OK:issue="記録先を作れません";return false
	var tmp:=absolute+".tmp";var file:=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:issue="記録を保存できません";return false
	file.store_string(JSON.stringify({"version":1,"entries":next}));file.close()
	if DirAccess.rename_absolute(tmp,absolute)!=OK:issue="記録の置換に失敗しました";return false
	entries=next;issue="";return true
