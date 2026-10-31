extends RefCounted
## v002の造形用数式。物理接触は書き出した地面へのレイを優先する。
const Z_MIN: float = -20.0
const Z_MAX: float = 16.0

static func center(z: float) -> float:
	return 12.9 + sin(z * .17 + .5) + .22 * sin(z * .47)

static func widths(z: float) -> Vector2:
	return Vector2(.88 + .14 * sin(z * .22 + .2) + .06 * sin(z * .61), .94 + .19 * sin(z * .18 + 1.4))

static func bank_widths(z: float) -> Vector2:
	return Vector2(1.25 + .28 * sin(z * .13 + .4), 1.0 + .24 * cos(z * .20 + .3))

static func water_height(z: float) -> float:
	return -.20 - .003 * (z + 20.0)

static func original_height(x: float, z: float) -> float:
	return .10 * sin(.52 * x + .3) * cos(.44 * -z) + .055 * sin(.9 * -z + .3 * x)

static func central_depth(z: float) -> float:
	return .20 + .06 * (1.0 + sin(z * .28)) + .11 * exp(-pow((z + 7.0) / 2.8, 2.0)) - .09 * exp(-pow((z - 5.0) / 2.0, 2.0))

static func excavation_mask(x: float, z: float) -> float:
	var side: int = 0 if x < center(z) else 1
	var distance: float = absf(x - center(z))
	var extent: float = widths(z)[side] + bank_widths(z)[side]
	return (1.0 if distance < extent else 0.0) * smoothstep(-22.0, -20.0, z) * (1.0 - smoothstep(16.0, 18.0, z))

static func ground_height(x: float, z: float) -> float:
	var old: float = original_height(x, z)
	var dx: float = x - center(z)
	var side: int = 0 if dx < 0 else 1
	var width: float = widths(z)[side]
	var bank: float = bank_widths(z)[side]
	var distance: float = absf(dx)
	if distance >= width + bank: return old
	var height: float
	if distance <= width:
		var u: float = dx / width
		var depth: float = central_depth(z) * pow(maxf(0.0, 1.0 - u * u), .72) * (1.0 + .25 * u)
		height = water_height(z) - .015 - depth
	else:
		var transition: float = smoothstep(width, width + bank, distance)
		height = lerpf(water_height(z) - .015, old, pow(transition, .9 if side == 0 else 1.1))
	var longitudinal: float = smoothstep(-22.0, -20.0, z) * (1.0 - smoothstep(16.0, 18.0, z))
	return lerpf(old, height, longitudinal)

static func water_depth(x: float, z: float) -> float:
	return maxf(0.0, water_height(z) - ground_height(x, z))
