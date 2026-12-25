class_name OceanConfiguration
extends Resource
## Artist-facing ocean parameters (PROJECT_DESIGN.md 26.4).
##
## Configuration only; runtime state lives in OceanRoot / WaveController.
## The ocean's dimensions are fixed by OceanBounds for now: the mouse
## passthrough polygon and the camera framing are derived from them.

@export_group("Geometry")
## Grid cells per side of the water surface (and per wall edge). 32 low, 64 medium, 96 high.
@export_range(8, 256, 1) var surface_cells: int = 64
## Extra culling margin (units) so shader-displaced geometry is never culled early.
@export_range(0.0, 1.0, 0.01) var extra_cull_margin: float = 0.3

@export_group("Waves")
@export var wave_settings: WaveSettings

@export_group("Water color")
## Vertical gradient: surface -> middle -> floor (02_WATER_RENDERING.md 2.16).
@export var shallow_color := Color("78efe1")
@export var mid_color := Color("168db7")
@export var deep_color := Color("103b66")
## Beer-Lambert absorption per RGB channel, per unit of optical distance.
## Red is absorbed fastest, so far water turns blue-green.
@export var absorption := Vector3(0.6, 0.24, 0.13)
## Color of the opaque far boundary before the water in front of it tints it.
@export var backdrop_color := Color("b8f2f2")

@export_group("Surface")
## Tint blended in at grazing angles on the surface (Fresnel).
@export var sky_color := Color("d1faff")
@export var waterline_color := Color("e0ffff")
## Color of the reflected sky overhead (sky_color is its horizon).
@export var sky_zenith_color := Color("73b3f2")
## Slope of the fine ripples that break up the glint. 0 = smooth.
@export_range(0.0, 0.4, 0.005) var ripple_strength: float = 0.15
@export var foam_color := Color("f5ffff")
## Opacity of crest and wall foam. 0 = no foam.
@export_range(0.0, 1.0, 0.01) var foam_amount: float = 0.85

@export_group("Lighting")
## Direction the sunlight travels, in OCEAN-LOCAL space (rotates with the diorama).
@export var sun_direction := Vector3(-0.35, -1.0, -0.25)
@export_range(0.0, 1.0, 0.01) var ambient: float = 0.45

@export_group("Caustics")
## Seamless noise texture; the shader scrolls two layers of it. Null disables the pattern.
@export var caustic_texture: Texture2D
@export var caustic_color := Color("fffad9")
@export_range(0.0, 3.0, 0.05) var caustic_intensity: float = 1.2
## Texture repeats per ocean unit.
@export_range(0.05, 2.0, 0.01) var caustic_scale: float = 0.25
