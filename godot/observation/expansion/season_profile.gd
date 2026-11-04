extends Resource
## 季節の型。夏を基準に共有モデルの色・葉量・積雪・光を変える。
@export var id := "summer"
@export var display_name := "夏"
@export var vegetation_multiplier := Color.WHITE
@export_range(0.0, 1.0) var leaf_fraction := 1.0
@export_range(0.0, 1.0) var snow_cover := 0.0
@export var light_multiplier := Color.WHITE
@export_range(0.1, 2.0) var energy_multiplier := 1.0
