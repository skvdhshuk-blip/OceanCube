extends Node
## Cross-system events for cases where a direct reference is unsuitable.
##
## Keep this small. Prefer explicit references wired in main.gd.

## Something the user is actively doing (drag, wheel, inertia, reset animation).
## PerformanceController uses it to boost the frame rate.
@warning_ignore("unused_signal")
signal activity_reported

## Emitted by PerformanceController after the effective mode changed.
## [param mode] is a PerformanceController.PerformanceMode value.
@warning_ignore("unused_signal")
signal performance_mode_changed(mode: int)
