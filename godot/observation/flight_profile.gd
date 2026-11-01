extends Resource
class_name FlightProfile
## 飛び方の型（docs/development/FLIGHT_PATTERNS_PLAN.md）。蝉の種類と状態ごとに1つ作り、操作部品が読む。
## 新しい種類・状態を足すときは、この型の .tres を1つ足す（flight_profiles/）。

@export var id := "abura_normal"
@export var display_name := "ふつう"
@export var species := "aburazemi"           ## 種類（将来のモデル切り替え用）
@export var state := "normal"                ## normal / startled / tired など
@export_group("翅と体")
@export var action := "Fly"                  ## 羽ばたきの動き（Fly / FlyFast / FlyTired）
@export var wingbeat_scale := 1.0            ## 羽ばたきの再生速度
@export var bank_gain := 0.35                ## 曲がる速さ（ラジアン/秒）あたりの体の傾き
@export var max_bank_deg := 35.0
@export var bob_height := 0.004              ## 上下の揺れ（m）
@export var bob_rate := 1.6                  ## 揺れの速さ（回/秒）
@export_group("移動")
@export var speed := 0.40                    ## 最高の速さ（m/秒）
@export var accel := 0.9                     ## 加速・減速の強さ（m/秒²）
@export var turn_rate := 2.4                 ## 向きを変える速さ（ラジアン/秒）
@export var climb_speed := 0.26              ## 上昇の速さ（m/秒）
@export var sink_rate := 0.0                 ## 何もしなくても沈む速さ（m/秒）
@export_group("癖")
@export var wander := 0.0                    ## ふらつき・ジグザグの強さ（0〜1）
@export var wander_rate := 1.2               ## ふらつきの速さ（回/秒）
@export_group("体力")
@export var stamina_seconds := 0.0           ## 続けて飛べる秒数（0 なら無制限）
@export var tired_profile_id := ""           ## 体力が尽きたら移る型
