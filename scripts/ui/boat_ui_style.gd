class_name BoatUIStyle
extends RefCounted
## Colors, fonts and small widget builders for the boat panel (design reference:
## FishingBoatUI/FishingBoat.html). All sizes are in design pixels: the panel is laid out as a
## 980 x 636 screen and the popup window scales it with Window.content_scale_factor.

const BACKGROUND := Color("020d19")
const PANEL_BORDER := Color("204663")
const BORDER_BRIGHT := Color("32668f")
const PRIMARY_TEXT := Color("e7edf4")
const SECONDARY_TEXT := Color("a7bccc")
const CYAN := Color("35bdff")
const BLUE := Color("79b8df")
const GREEN := Color("52d779")
const PURPLE := Color("ad74ff")
const ICON_COLOR := Color("7695ae")

const FONT_BARLOW_BOLD := "res://assets/ui/boat/fonts/BarlowCondensed-Bold.ttf"
const FONT_BARLOW_SEMIBOLD := "res://assets/ui/boat/fonts/BarlowCondensed-SemiBold.ttf"
const FONT_ROBOTO := "res://assets/ui/boat/fonts/RobotoCondensed-Variable.ttf"

## Rasterize icons at this multiple of their layout size so they stay sharp when the window scales up.
const ICON_OVERSAMPLE := 2.0

static var _icon_cache: Dictionary = {}


static func font_bold() -> Font:
	return load(FONT_BARLOW_BOLD) as Font


static func font_semibold() -> Font:
	return load(FONT_BARLOW_SEMIBOLD) as Font


static func font_body() -> Font:
	return load(FONT_ROBOTO) as Font


## A Lucide icon as a texture. [param size] is the layout size in design pixels.
static func icon(icon_name: String, size: float, color: Color = ICON_COLOR, stroke_width: float = 1.7) -> Texture2D:
	var key := "%s/%d/%s/%.2f" % [icon_name, roundi(size), color.to_html(), stroke_width]
	if _icon_cache.has(key):
		return _icon_cache[key] as Texture2D
	var inner: String = BoatUIIcons.ICONS.get(icon_name, "")
	var svg := (
		'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" '
		+ 'stroke="#%s" stroke-opacity="%.3f" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round">%s</svg>'
	) % [color.to_html(false), color.a, stroke_width, inner]
	var image := Image.new()
	var error := image.load_svg_from_string(svg, size * ICON_OVERSAMPLE / 24.0)
	if error != OK:
		push_warning("BoatUIStyle: icon '%s' did not rasterize (error %d)" % [icon_name, error])
		return null
	var texture := ImageTexture.create_from_image(image)
	_icon_cache[key] = texture
	return texture


## A TextureRect showing an icon at [param size] design pixels.
static func icon_rect(icon_name: String, size: float, color: Color = ICON_COLOR, stroke_width: float = 1.7) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = icon(icon_name, size, color, stroke_width)
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func label(text: String, font: Font, font_size: int, color: Color, uppercase: bool = false) -> Label:
	var result := Label.new()
	result.text = text.to_upper() if uppercase else text
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_font_override("font", font)
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return result


static func box(fill: Color, border: Color, radius: float, border_width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(roundi(radius))
	style.anti_aliasing = true
	return style


## The dark glass panel used for the three side panels.
static func panel_style() -> StyleBoxFlat:
	var style := box(Color("081d30", 0.93), PANEL_BORDER, 8.0)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0.0, 3.0)
	return style


static func card_style(hovered: bool = false) -> StyleBoxFlat:
	return box(Color("10334e") if hovered else Color("0b2437"), Color("34698d") if hovered else Color("15344d"), 5.0)
