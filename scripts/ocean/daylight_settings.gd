class_name DaylightSettings
extends Resource
## Tuning for the day/night cycle (see DaylightModel). Configuration only.
##
## Times are LOCAL clock hours in [0, 24). The clock is the operating system's, so the cycle
## follows the time zone the PC is set to (including daylight saving), unless
## [member use_system_time_zone] is off.

@export_group("Clock")
@export var enabled: bool = true
## true = use the OS time zone. false = UTC + [member utc_offset_hours].
@export var use_system_time_zone: bool = true
## Only used when [member use_system_time_zone] is false. Example: 5.5 for India, -8 for PST.
@export_range(-12.0, 14.0, 0.25) var utc_offset_hours: float = 0.0
## Seconds between clock reads. The light changes slowly, so there is no reason to do it every frame.
@export_range(0.1, 60.0, 0.1) var update_interval: float = 1.0

@export_group("Day")
@export_range(0.0, 12.0, 0.25) var sunrise_hour: float = 6.5
@export_range(12.0, 24.0, 0.25) var sunset_hour: float = 18.5
## Length of dawn and dusk. The light fades over this many hours centred on sunrise / sunset.
@export_range(0.1, 4.0, 0.1) var twilight_hours: float = 1.5

@export_group("Light")
## Sun / moon position at its highest, as a direction FROM the ocean (ocean-local, +Y up, -Z north, +X east).
## The sun rises in +X, crosses this lean and sets in -X.
@export var sun_lean := Vector3(0.0, 1.0, 0.3)
## The light never gets flatter than this (y component before normalizing); keeps side lighting readable.
@export_range(0.1, 1.0, 0.01) var min_elevation: float = 0.3
## Overall brightness at night (1 = midday).
@export_range(0.0, 1.0, 0.01) var night_brightness: float = 0.3
## Directional (sun / moon) strength at night relative to day.
@export_range(0.0, 1.0, 0.01) var night_sun_energy: float = 0.35
## Ambient at night; the daytime ambient comes from OceanConfiguration.
@export_range(0.0, 1.0, 0.01) var night_ambient: float = 0.22
## Caustics are sunlight; they fade to this fraction at night.
@export_range(0.0, 1.0, 0.01) var night_caustics: float = 0.1

@export_group("Colors")
@export var day_tint := Color(1.0, 1.0, 1.0)
@export var twilight_tint := Color(1.0, 0.78, 0.66)
@export var night_tint := Color(0.5, 0.6, 1.0)
