class_name ReefNavigator
extends RefCounted
## Chart clicks are in unwrapped world XZ. Cache shallow texels for one period,
## then build a small local search grid only when a straight course is obstructed.

const CELL := 0.25
const SEARCH_MARGIN := 4.0
const SAMPLE_STEP := CELL * 0.25

var _map: SeabedMap
var _blocked := PackedVector2Array()
var _pitch: float


func setup(map: SeabedMap, clearance: float) -> void:
	_map = map
	_blocked.clear()
	_pitch = map.get_period() / ceilf(map.get_period() / CELL)
	var count := roundi(map.get_period() / _pitch)
	var mask := PackedByteArray()
	mask.resize(count * count)
	var texel := map.get_period() / map.size
	# Inflate the high terrain so turns can cut a corner without grounding.
	var radius := BoatModel.ROD_TIP.x + clearance + texel * 0.71
	var reach := ceili(radius / _pitch)
	for i: int in map.heights.size():
		if map.heights[i] < SeabedMap.NAVIGATION_LIMIT:
			continue
		var point := (Vector2(i % map.size, floori(float(i) / map.size)) + Vector2.ONE * 0.5) * texel
		var center := Vector2i((point / _pitch).round())
		for y: int in range(center.y - reach, center.y + reach + 1):
			for x: int in range(center.x - reach, center.x + reach + 1):
				if (Vector2(x, y) * _pitch).distance_squared_to(point) <= radius * radius:
					mask[posmod(y, count) * count + posmod(x, count)] = 1
	for i: int in mask.size():
		if mask[i]:
			_blocked.append(Vector2(i % count, floori(float(i) / count)) * _pitch)


func clear_course(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1, ceili(a.distance_to(b) / SAMPLE_STEP))
	for i: int in range(1, steps + 1):
		if not _map.is_navigable(a.lerp(b, float(i) / steps)):
			return false
	return true


## Connect exact endpoints to free grid cells. A click on rock snaps to the
## closest safe cell, preferring the near side when several are equally close.
func _connect(grid: AStarGrid2D, point: Vector2, other: Vector2, snap: bool) -> Vector2i:
	var center := Vector2i((point / _pitch).round())
	var best := grid.region.end
	var score := INF
	for ring: int in ceili(SEARCH_MARGIN / _pitch):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var cell := center + Vector2i(x, y)
				if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
					continue
				var p := Vector2(cell) * _pitch
				var cost := p.distance_to(point) + 0.1 * p.distance_to(other)
				if cost < score and (snap or clear_course(point, p)):
					score = cost
					best = cell
		if best != grid.region.end:
			break
	return best


## Return only future waypoints, ending with the actual anchorage.
func plan(start: Vector2, goal: Vector2) -> PackedVector2Array:
	var route := PackedVector2Array()
	if not start.is_finite() or not goal.is_finite() or not _map.is_navigable(start):
		return route
	var snap := not _map.is_navigable(goal)
	if not snap and clear_course(start, goal):
		route.append(goal)
		return route
	var grid := AStarGrid2D.new()
	var region := Rect2(start, Vector2.ZERO).expand(goal).grow(SEARCH_MARGIN)
	var first := Vector2i((region.position / _pitch).floor())
	var last := Vector2i((region.end / _pitch).ceil())
	grid.region = Rect2i(first, last - first + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * _pitch
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var period := _map.get_period()
	for cell: Vector2 in _blocked:
		var tile := ((region.position - cell) / period).floor()
		var origin := cell + tile * period
		for y: int in ceili(region.size.y / period) + 2:
			for x: int in ceili(region.size.x / period) + 2:
				var id := Vector2i(((origin + Vector2(x, y) * period) / _pitch).round())
				if grid.is_in_boundsv(id):
					grid.set_point_solid(id)
	var source := _connect(grid, start, goal, false)
	var target := _connect(grid, goal, start, snap)
	if source == grid.region.end or target == grid.region.end:
		return route
	var path := grid.get_point_path(source, target)
	if path.is_empty():
		return route
	if not snap and not path[-1].is_equal_approx(goal):
		path.append(goal)
	# Collapse grid steps into straight legs. Keep the padded corridor at bends.
	var anchor := start
	var cursor := 0
	while cursor < path.size():
		var far := cursor
		# Search backwards from the destination to skip redundant grid points.
		for i: int in range(path.size() - 1, cursor, -1):
			if _corridor_clear(grid, anchor, path[i]):
				far = i
				break
		if not clear_course(anchor, path[far]):
			return PackedVector2Array()
		anchor = path[far]
		route.append(anchor)
		cursor = far + 1
	return route


func _corridor_clear(grid: AStarGrid2D, a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / SAMPLE_STEP)
	for i: int in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if grid.is_point_solid(Vector2i((p / _pitch).round())):
			return false
	return true
