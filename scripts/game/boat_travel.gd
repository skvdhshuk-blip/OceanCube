class_name BoatTravel
extends RefCounted
## Where the boat is in the endless world and how it gets to where the player sent it.
## Pure simulation (no nodes), so it is tested headless.
##
## The boat never leaves the middle of the cube: the sea floor scrolls past it instead. This class
## owns the boat's position in WORLD space (unbounded, the world repeats) and its heading.
##
## Units: ocean units and seconds. World axes are the ocean axes, north is -Z. Heading is the yaw of
## the bow: forward = (-sin yaw, -cos yaw), the same convention as Boat and BuoyancySolver.
## Everything is frame-rate independent.

## Slowest speed while the destination is still outside the arrival radius, so the boat never crawls forever.
const CREEP_SPEED := 0.012

var position := Vector2.ZERO
## Yaw in radians.
var heading: float = 0.0
## Ocean units per second along the heading; never negative.
var speed: float = 0.0
var destination := Vector2.ZERO
var has_destination: bool = false

var max_speed: float = 0.1
var acceleration: float = 0.03
var brake_deceleration: float = 0.05
var turn_rate: float = deg_to_rad(14.0)
var arrival_radius: float = 0.12


func configure(settings: BoatSettings) -> void:
	max_speed = settings.max_speed
	acceleration = settings.acceleration
	brake_deceleration = settings.brake_deceleration
	turn_rate = deg_to_rad(settings.turn_rate_degrees)
	arrival_radius = settings.arrival_radius


static func forward_of(yaw: float) -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))


## Yaw that points the bow along [param direction].
static func yaw_of(direction: Vector2) -> float:
	return atan2(-direction.x, -direction.y)


func get_forward() -> Vector2:
	return forward_of(heading)


func set_destination(point: Vector2) -> void:
	destination = point
	has_destination = true


## Drops the destination: the boat brakes and stays where it ends up.
func clear_destination() -> void:
	has_destination = false


func is_moving() -> bool:
	return speed > 0.001


## Speed as a fraction of the top speed, 0..1.
func get_speed_fraction() -> float:
	return clampf(speed / maxf(max_speed, 0.0001), 0.0, 1.0)


## How fast the scenery slides past the boat, ocean-local units per second.
func get_scroll_velocity() -> Vector2:
	return -get_forward() * speed


## Straight-line distance to the destination (0 when there is none).
func get_distance_to_destination() -> float:
	return position.distance_to(destination) if has_destination else 0.0


## Rough time to sail [param distance] from rest to a stop at the top speed (for the chart's estimate).
func estimate_seconds(distance: float) -> float:
	var ramp := 0.5 * max_speed * (1.0 / acceleration + 1.0 / brake_deceleration)
	return distance / max_speed + ramp * 0.5


## Advances by [param delta] seconds. Returns true in the step in which the boat arrives (and anchors).
func step(delta: float) -> bool:
	var arrived := false
	var desired_speed := 0.0
	if has_destination:
		var to_target := destination - position
		var distance := to_target.length()
		if distance <= arrival_radius:
			has_destination = false
			arrived = true
		else:
			var error := wrapf(yaw_of(to_target) - heading, -PI, PI)
			var max_turn := turn_rate * delta
			heading = wrapf(heading + clampf(error, -max_turn, max_turn), -PI, PI)
			# Slow down so that the boat just stops at the arrival radius, and not at all while the bow points away.
			var braking_limit := sqrt(2.0 * brake_deceleration * (distance - arrival_radius))
			var alignment := clampf(cos(error), 0.0, 1.0)
			desired_speed = maxf(minf(max_speed, braking_limit), CREEP_SPEED) * alignment * alignment
	if desired_speed > speed:
		speed = minf(desired_speed, speed + acceleration * delta)
	else:
		speed = maxf(desired_speed, speed - brake_deceleration * delta)
	position += get_forward() * speed * delta
	return arrived
