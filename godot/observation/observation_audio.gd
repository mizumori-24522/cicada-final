extends Node3D
## 音源を選んだ後に観察画面へ接続する部品。既存シーンにはまだ追加しない。
const ROLES := ["sing", "reaction", "distant", "wind"]
const DEFAULT_LEVELS := {"master": 0.5, "cicada": 0.7, "environment": 0.25}
const FADE_SECONDS := 0.2
var levels: Dictionary = DEFAULT_LEVELS.duplicate()
var status: Dictionary = {}
var _players: Dictionary = {}
var _envelopes: Dictionary = {}
var _previous_action := ""
var _paused := false
var _last_wind := 0.0

func _ready() -> void:
	for role: String in ROLES:
		var player: Node
		if role in ["sing", "reaction", "distant"]:
			var spatial := AudioStreamPlayer3D.new()
			spatial.unit_size = 1.0
			spatial.max_distance = 45.0
			spatial.max_db = -6.0
			spatial.max_polyphony = 1
			player = spatial
		else:
			player = AudioStreamPlayer.new()
		player.name = role.capitalize()
		player.volume_db = -80.0
		add_child(player)
		_players[role] = player
		_envelopes[role] = 0.0
		status[role] = "素材未選定"

func load_catalog(path: String) -> bool:
	clear_sources()
	if not FileAccess.file_exists(path):
		return false
	if FileAccess.get_file_as_bytes(path).size() > 65536:
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("schema", 0) != 1 or not data.get("sources") is Dictionary:
		return false
	for role: String in ROLES:
		var entry: Variant = data["sources"].get(role, {})
		if not entry is Dictionary or entry.get("approved", false) != true:
			continue
		var asset := str(entry.get("path", ""))
		if not asset.begins_with("res://sounds/") or ".." in asset or asset.get_extension().to_lower() not in ["ogg", "wav"]:
			status[role] = "音源パスを確認してください"
			continue
		if str(entry.get("source_url", "")).is_empty() or str(entry.get("license", "")).is_empty():
			status[role] = "出典・利用条件が未記録"
			continue
		if not ResourceLoader.exists(asset):
			status[role] = "選定済み・ファイル未配置"
			continue
		var resource: Resource = load(asset)
		if not resource is AudioStream:
			status[role] = "音源を読み込めません"
			continue
		set_source(role, resource)
	return true

func clear_sources() -> void:
	for role: String in ROLES:
		if not _players.has(role):
			continue
		_players[role].stop()
		_players[role].stream = null
		_envelopes[role] = 0.0
		status[role] = "素材未選定"
	_previous_action = ""

func set_source(role: String, source: AudioStream) -> bool:
	if not _players.has(role) or source == null:
		return false
	# ResourceLoaderのキャッシュや別プレイヤーのループ設定を変えない。
	var own := source.duplicate() as AudioStream
	if own is AudioStreamOggVorbis:
		own.loop = role != "reaction"
	elif own is AudioStreamWAV:
		own.loop_mode = AudioStreamWAV.LOOP_FORWARD if role != "reaction" else AudioStreamWAV.LOOP_DISABLED
		if role != "reaction":
			own.loop_begin = 0
			own.loop_end = int(round(own.get_length() * own.mix_rate))
	else:
		return false
	_players[role].stop()
	_players[role].stream = own
	_players[role].stream_paused = _paused
	_envelopes[role] = 0.0
	status[role] = "読込済み"
	return true

func set_level(group: String, value: float) -> bool:
	if not levels.has(group) or not is_finite(value):
		return false
	levels[group] = clampf(value, 0.0, 1.0)
	_apply_volumes()
	return true

func set_paused(value: bool) -> void:
	_paused = value
	for player: Node in _players.values():
		player.stream_paused = value

func sync(action: String, paused: bool, emitter: Vector3, wind_strength: float, delta: float) -> void:
	if not emitter.is_finite() or not is_finite(wind_strength) or not is_finite(delta) or delta < 0:
		return
	set_paused(paused)
	_players["sing"].global_position = emitter
	_players["reaction"].global_position = emitter
	if paused:
		return
	_last_wind = clampf(wind_strength, 0.0, 1.0)
	for role: String in ROLES:
		var player: Node = _players[role]
		if player.stream == null:
			continue
		if role == "reaction":
			if action == "Final" and _previous_action != "Final":
				_envelopes[role] = 1.0
				player.play()
			elif action != "Final":
				_envelopes[role] = move_toward(float(_envelopes[role]), 0.0, delta / FADE_SECONDS)
				if _envelopes[role] <= 0.0:
					player.stop()
			continue
		var target := 1.0
		if role == "sing" and action != "Sing":
			target = 0.0
		elif role == "wind":
			target = _last_wind
		if target > 0.0 and not player.playing:
			player.play()
		_envelopes[role] = move_toward(float(_envelopes[role]), target, delta / FADE_SECONDS)
		if target == 0.0 and _envelopes[role] <= 0.0:
			player.stop()
	_previous_action = action
	_apply_volumes()

func set_distant_position(point: Vector3) -> void:
	if point.is_finite():
		_players["distant"].global_position = point

func reset() -> void:
	for player: Node in _players.values():
		player.stop()
		player.stream_paused = false
	for role: String in ROLES:
		_envelopes[role] = 0.0
	_previous_action = ""
	_paused = false
	_last_wind = 0.0
	levels = DEFAULT_LEVELS.duplicate()
	_apply_volumes()

func _apply_volumes() -> void:
	for role: String in ROLES:
		var group := "cicada" if role in ["sing", "reaction"] else "environment"
		var gain: float = levels["master"] * levels[group] * float(_envelopes.get(role, 0.0))
		_players[role].volume_db = clampf(linear_to_db(maxf(gain, 0.0001)), -80.0, -6.0)

func get_stats() -> Dictionary:
	var channels := {}
	for role: String in ROLES:
		var player: Node = _players[role]
		channels[role] = {"status": status[role], "loaded": player.stream != null,
			"playing": player.playing, "paused": player.stream_paused,
			"envelope": _envelopes[role], "volume_db": player.volume_db}
	return {"levels": levels.duplicate(), "paused": _paused, "action": _previous_action,
		"wind_strength": _last_wind, "channels": channels}
