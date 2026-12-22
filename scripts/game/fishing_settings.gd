class_name FishingSettings
extends Resource
## Tuning for the automatic fishing: where the hook hangs, how long the boat waits for a bite,
## how fast a hooked fish is reeled in, and how fast fish come back.
## Units: seconds and ocean-local units. Future upgrades (rod, bait) will modify these numbers at runtime.

@export_group("Hook")
## How far below the water surface the hook hangs, under the rod tip.
@export_range(0.3, 2.0, 0.05) var hook_depth: float = 0.9
## Only a fish within this distance of the hook can be called to it. If none is, the boat waits a little and tries again.
@export_range(0.2, 5.0, 0.1) var bite_range: float = 2.2
## A fish that has not reached the hook after this long loses interest and swims on.
@export_range(1.0, 30.0, 0.5, "suffix:s") var approach_timeout: float = 8.0

@export_group("Catching")
## The hook waits this long (random in the range) before the nearest fish is called to it.
@export_range(0.5, 600.0, 0.5, "suffix:s") var bite_delay_min: float = 6.0
@export_range(0.5, 600.0, 0.5, "suffix:s") var bite_delay_max: float = 20.0
## How long a hooked fish takes to be reeled to the boat; the catch counts when it arrives.
@export_range(0.2, 10.0, 0.1, "suffix:s") var catch_animation_seconds: float = 1.3
## Pause after landing a fish while the hook goes back down.
@export_range(0.0, 10.0, 0.1, "suffix:s") var recast_delay: float = 1.5

@export_group("Respawn")
## A caught fish stays gone this long (random in the range), then a new one swims in from the edge of the ocean.
@export_range(0.0, 600.0, 0.5, "suffix:s") var respawn_delay_min: float = 10.0
@export_range(0.0, 600.0, 0.5, "suffix:s") var respawn_delay_max: float = 25.0
