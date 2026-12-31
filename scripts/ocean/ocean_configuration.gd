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

@export_group("Depth visibility")
## How much is hidden at the floor (0 = off), and the depth where fading starts (0 = surface, 1 = floor).
@export_range(0.0, 1.0, 0.01) var depth_murk: float = 0.6
@export_range(0.0, 1.0, 0.01) var depth_murk_start: float = 0.3

@export_group("Painted Sea")
@export var painted_sea: bool = true
@export_range(0.0, 1.0, 0.01) var painted_churn: float = 0.62
## 0 = painted noise whitecaps, 1 = simulated FFT foam in the painted colors.
@export_range(0.0, 1.0, 0.01) var painted_fft_foam: float = 1.0
@export_range(0.0, 1.0, 0.01) var painted_density: float = 0.86
@export var painted_deep := Color("063364")
@export var painted_crest := Color("25e5bd")

@export_group("Surface")
## Tint blended in at grazing angles on the surface (Fresnel).
@export var sky_color := Color("a6cfe6")
@export var waterline_color := Color("e0ffff")
## Color of the reflected sky overhead (sky_color is its horizon).
@export var sky_zenith_color := Color("5585b5")
## Water-to-air index ratio. 1.333 gives a critical angle of about 48.6 degrees.
@export_range(1.01, 1.6, 0.001) var water_ior: float = 1.333
## Apparent distance below the waves in ocean units for the upward view.
@export_range(0.5, 3.0, 0.01) var snell_eye_depth: float = 1.32
## Reflectance at normal incidence. Air to water is about 2%.
@export_range(0.0, 1.0, 0.005) var base_reflection: float = 0.02
## Fraction of wave slope used for reflection and sunlight, independent of geometry.
@export_range(0.0, 1.0, 0.01) var reflection_detail: float = 0.88
@export_range(0.0, 1.0, 0.005) var minimum_opacity: float = 0.075
@export_range(0.0, 1.0, 0.01) var maximum_opacity: float = 0.65
@export_range(0.0, 3.0, 0.01) var slope_opacity: float = 0.85
## FFT sun and crest lighting.
@export_range(0.05, 1.0, 0.01) var sun_roughness: float = 0.29
@export_range(0.0, 1.0, 0.01) var scatter_strength: float = 0.22
## Gerstner fallback only.
@export_range(0.0, 1.0, 0.01) var glint_strength: float = 0.25
## Slope of the fine ripples that break up the glint. 0 = smooth.
@export_range(0.0, 0.4, 0.005) var ripple_strength: float = 0.08
@export var foam_color := Color("f5ffff")
## Opacity of crest and wall foam. 0 = no foam.
@export_range(0.0, 1.0, 0.01) var foam_amount: float = 0.65

@export_group("Unpainted Sea")
## Surface body colour and opacity with "Painted Sea" off (FFT only).
@export var sea_color := Color("0a3042")
@export_range(0.0, 1.0, 0.01) var sea_opacity: float = 0.75
## Small tiling lace pattern that sharpens the simulated foam, how strongly, and its repeats per unit.
@export var foam_detail_map: Texture2D = preload("res://resources/ocean/foam_detail.tres")
@export_range(0.0, 1.0, 0.01) var foam_detail: float = 0.85
@export_range(0.2, 3.0, 0.05) var foam_detail_scale: float = 0.8

@export_group("Night")
## Night-only blend. Zero restores the standard day/night palette.
@export_range(0.0, 1.0, 0.01) var night_mix: float = 1.0

## Surface coverage at full night, before foam and grazing reflections.
@export_range(0.0, 1.0, 0.01) var night_opacity: float = 0.84
## Approximate beam length below the waterline, in ocean units.
@export_range(0.2, 2.0, 0.05) var lantern_shaft_length: float = 1.35
@export_range(0.0, 2.0, 0.05) var lantern_shaft_strength: float = 0.75

@export_group("Lighting")
## Direction the sunlight travels, in OCEAN-LOCAL space (rotates with the diorama).
@export var sun_direction := Vector3(-0.35, -1.0, -0.25)
@export_range(0.0, 1.0, 0.01) var ambient: float = 0.45

@export_group("Caustics")
## Seamless black and white web; the shader multiplies two moving reads of it.
@export var caustic_texture: Texture2D
@export var caustic_color := Color("fffad9")
@export_range(0.0, 3.0, 0.05) var caustic_intensity: float = 1.2
## Texture repeats per ocean unit.
@export_range(0.05, 2.0, 0.01) var caustic_scale: float = 0.25
## Higher = slower breathing of the pattern (a full cycle takes about 6.3 times this, in seconds).
@export_range(0.1, 10.0, 0.1) var caustic_slowdown: float = 5.0
## How much the tiling grows and shrinks, as a fraction of the scale.
@export_range(0.0, 0.25, 0.0025) var caustic_breathing: float = 0.0325
