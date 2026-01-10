class_name DepthManager
extends RefCounted

# Play area bounds for perspective calculation (grass area only)
const NEAR_Y: float = 1150.0  # Bottom of grass area (closest to camera)
const FAR_Y: float = 550.0    # Top of grass area (furthest from camera)
const MIN_SCALE: float = 0.6  # Scale at far distance
const MAX_SCALE: float = 1.3  # Scale at near distance

# Calculate perspective scale based on Y position
static func get_scale_for_y(y: float) -> float:
	var t = (y - FAR_Y) / (NEAR_Y - FAR_Y)
	t = clamp(t, 0.0, 1.0)
	return lerpf(MIN_SCALE, MAX_SCALE, t)

# Calculate shadow offset based on flying height
static func get_shadow_offset(height: float) -> Vector2:
	return Vector2(height * 0.3, height * 0.5)

# Calculate shadow alpha based on flying height (higher = lighter shadow)
static func get_shadow_alpha(height: float) -> float:
	return clamp(0.5 - (height / 150.0) * 0.25, 0.15, 0.5)

# Calculate shadow scale based on flying height (higher = smaller shadow)
static func get_shadow_scale(height: float) -> Vector2:
	var scale_factor = 1.0 - (height / 200.0) * 0.4
	scale_factor = clamp(scale_factor, 0.4, 1.0)
	return Vector2(scale_factor, scale_factor * 0.5)
