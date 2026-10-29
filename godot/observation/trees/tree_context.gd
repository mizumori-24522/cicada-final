extends Node3D
## 旧ヘルパーが読む状態を各木へ渡す。時計そのものは世界の草だけが持つ。
var _grass: Node
var _gust: Node
var _paused := false
var _tree_wind: Node
