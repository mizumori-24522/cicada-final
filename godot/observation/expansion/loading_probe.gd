extends Node3D
## 読み込みテスト専用。非同期_ready中と、配置後のエラーを再現する。
@export var fail_after_ready := false
var expansion_ready := false
var _errors: Array[String] = []
func _ready() -> void:
	for _i in 3: await get_tree().process_frame
	if fail_after_ready: _errors.append("テスト用: 花の配置に失敗しました")
	else: expansion_ready = true
