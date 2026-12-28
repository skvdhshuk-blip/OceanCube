class_name DaylightModel
extends RefCounted
## Pure day/night model: local clock hour -> lighting. No nodes, no engine time, so it is unit-testable.
##
## Space: directions are OCEAN-LOCAL (+Y up, -Z north, +X east), like OceanConfiguration.sun_direction.
## The light source (sun by day, moon by night) follows one continuous half-circle per day/night:
## day:   east -> up -> west between sunrise and sunset,
## night: west -> up -> east between sunset and the next sunrise (the "moon" is only a second light source).
## Continuous at both switches, so the lighting never jumps.

## Lighting for one instant. Defaults are the midday look the shaders had before the cycle existed.
class State extends RefCounted:
	## Direction the light TRAVELS (ocean-local, normalized, pointing down).
	var light_direction := Vector3(-0.35, -1.0, -0.25)
	var moonlit: bool = true
	## 0 = night, 1 = full day.
	var daylight: float = 1.0
	## Multiplies the directional term of the stylized lighting (1 = full sun).
	var sun_energy: float = 1.0
	## Ambient light, same units as OceanConfiguration.ambient.
	var ambient: float = 0.45
	## Multiplies caustic intensity.
	var caustic_scale: float = 1.0
	## Brightness x color; multiplies the water color, backdrop and surface color. (1, 1, 1) = unchanged.
	var tint := Color.WHITE
	## The hour this state was computed for (for the debug overlay and tests).
	var hour: float = 12.0


## Light for [param hour] (any real number; it is wrapped into [0, 24)).
## [param day_ambient] is the ambient used at midday (OceanConfiguration.ambient).
static func evaluate(hour: float, settings: DaylightSettings, day_ambient: float) -> State:
	var h := wrap_hour(hour)
	var day := settings.sunset_hour - settings.sunrise_hour
	var night := 24.0 - day
	var half := settings.twilight_hours * 0.5

	var daylight := smoothstep(settings.sunrise_hour - half, settings.sunrise_hour + half, h) \
		* (1.0 - smoothstep(settings.sunset_hour - half, settings.sunset_hour + half, h))

	# Position on the single day/night circle: theta 0..PI is the day arc, PI..2PI the night arc.
	var theta: float
	if h >= settings.sunrise_hour and h <= settings.sunset_hour:
		theta = PI * (h - settings.sunrise_hour) / day
	else:
		var since_sunset := h - settings.sunset_hour
		if since_sunset < 0.0:
			since_sunset += 24.0
		theta = PI + PI * since_sunset / night
	# The moon stays above the horizon: mirror the lower half of the circle.
	var source := Vector3(cos(theta), absf(sin(theta)), 0.0)
	var lean := settings.sun_lean
	source.z = lean.z * source.y
	source.y = maxf(source.y * lean.y, settings.min_elevation)

	var twilight := 4.0 * daylight * (1.0 - daylight)
	var tint_color := settings.night_tint.lerp(settings.day_tint, daylight)
	tint_color = tint_color.lerp(settings.twilight_tint, twilight * 0.6)
	var brightness := lerpf(settings.night_brightness, 1.0, daylight)

	var state := State.new()
	state.hour = h
	state.light_direction = -source.normalized()
	state.daylight = daylight
	state.sun_energy = lerpf(settings.night_sun_energy, 1.0, daylight)
	state.ambient = lerpf(settings.night_ambient, day_ambient, daylight)
	state.caustic_scale = lerpf(settings.night_caustics, 1.0, daylight)
	state.tint = Color(tint_color.r * brightness, tint_color.g * brightness, tint_color.b * brightness, 1.0)
	return state


static func wrap_hour(hour: float) -> float:
	return fposmod(hour, 24.0)


## Local clock hour as a fraction (13:30:00 -> 13.5) from a datetime dictionary
## (Time.get_datetime_dict_from_system / get_datetime_dict_from_unix_time).
static func hour_from_datetime(datetime: Dictionary) -> float:
	return float(datetime.get("hour", 0)) + float(datetime.get("minute", 0)) / 60.0 + float(datetime.get("second", 0)) / 3600.0


## Hour in a fixed time zone from a UTC unix timestamp. Used when the OS time zone is not wanted, and by tests.
static func hour_from_unix(unix_utc: float, utc_offset_hours: float) -> float:
	return wrap_hour(fposmod(unix_utc, 86400.0) / 3600.0 + utc_offset_hours)
