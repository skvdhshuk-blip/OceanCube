class_name SeaEnvironment
extends Node3D
## What the fish need to know about the sea around them: the seabed height, the things to swim
## around and the spots worth a visit. All positions are OCEAN-LOCAL.
##
## The base class is an empty, static sea. `Seabed` (scrolling reef) and `UnderwaterTestProps`
## (fixed placeholders) implement it, so the fish never know which one they live in.


## Seabed height (ocean-local Y) at an ocean XZ point.
func get_terrain_height(_point: Vector2) -> float:
	return -2.0


## Bounding spheres Vector4(x, y, z, radius) fish must swim around.
func get_obstacles() -> Array[Vector4]:
	return []


## Spots a curious fish may visit, same format as [method get_obstacles].
func get_points_of_interest() -> Array[Vector4]:
	return []


## True when the scenery moves (the boat is sailing). Fish then re-read the obstacles every frame.
func is_scrolling() -> bool:
	return false


## Same data as [method get_obstacles] as flat arrays, for the fish simulation's hot loops.
func get_obstacle_centers() -> PackedVector3Array:
	return PackedVector3Array()


func get_obstacle_radii() -> PackedFloat32Array:
	return PackedFloat32Array()


## How far the scenery moved (ocean-local) since the last call. Things the fish remember, such as
## the spot they are swimming to, move by the same amount so they stay on their rock.
func consume_scenery_shift() -> Vector3:
	return Vector3.ZERO
