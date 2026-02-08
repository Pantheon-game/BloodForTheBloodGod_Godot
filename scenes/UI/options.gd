extends Control

@export var elements : Dictionary[String, Control]
@export var graphics_buttons : Dictionary[String, OptionButton]

var current_tab = "Display":
	set(value):
		elements[current_tab].visible = false
		current_tab = value
		elements[current_tab].visible = true

# Stored data for resolution/aspect ratio logic
var resolutions_by_aspect : Dictionary = {}
var all_resolutions : Array[Vector2i] = []
var current_display : int = 0
var vsync_enabled : bool = false

const SETTINGS_PATH := "user://settings.json"

# Hard-set standard aspect ratios
const STANDARD_ASPECT_RATIOS : Dictionary = {
	"16:9":  16.0 / 9.0,
	"16:10": 16.0 / 10.0,
	"21:9":  21.0 / 9.0,
	"32:9":  32.0 / 9.0,
	"4:3":   4.0 / 3.0,
	"5:4":   5.0 / 4.0,
}

# Common resolutions to offer (sorted descending)
const COMMON_RESOLUTIONS : Array[Vector2i] = [
	Vector2i(3840, 2160),
	Vector2i(2560, 1440),
	Vector2i(2560, 1080),
	Vector2i(1920, 1200),
	Vector2i(1920, 1080),
	Vector2i(1680, 1050),
	Vector2i(1600, 900),
	Vector2i(1440, 900),
	Vector2i(1366, 768),
	Vector2i(1280, 1024),
	Vector2i(1280, 800),
	Vector2i(1280, 720),
	Vector2i(1024, 768),
	Vector2i(800, 600),
]

# Common refresh rate caps to offer
const REFRESH_RATE_OPTIONS : Array[int] = [30, 60, 75, 120, 144, 165, 240]

# Window mode options
const WINDOW_MODE_NAMES : Array[String] = ["Windowed", "Fullscreen", "Borderless Windowed"]

# Display tab settings — returns the text displayed on the button
@onready var display_selected : String:
	get:
		return graphics_buttons["Display"].get_item_text(graphics_buttons["Display"].selected)
@onready var resolution : String:
	get:
		return graphics_buttons["Resolution"].get_item_text(graphics_buttons["Resolution"].selected)
@onready var aspect_ratio : String:
	get:
		return graphics_buttons["Aspect Ratio"].get_item_text(graphics_buttons["Aspect Ratio"].selected)
@onready var preset : String:
	get:
		return graphics_buttons["Preset"].get_item_text(graphics_buttons["Preset"].selected)
@onready var lighting : String:
	get:
		return graphics_buttons["Lighting"].get_item_text(graphics_buttons["Lighting"].selected)
@onready var reflection : String:
	get:
		return graphics_buttons["Reflections"].get_item_text(graphics_buttons["Reflections"].selected)
@onready var shadows : String:
	get:
		return graphics_buttons["Shadows"].get_item_text(graphics_buttons["Shadows"].selected)
@onready var textures : String:
	get:
		return graphics_buttons["Textures"].get_item_text(graphics_buttons["Textures"].selected)

# Functions for changing settings
@onready var graphics_funcs = {
	"Preset": func(): print(preset),
	"Lighting": func(): print(lighting),
	"Reflections": func(): print(reflection),
	"Shadows": func(): print(shadows),
	"Textures": func(): print(textures),
	"Display": func(): _apply_display(),
	"Resolution": func(): _apply_resolution(),
	"Aspect Ratio": func(): _apply_aspect_ratio(),
	"Window Mode": func(): _apply_window_mode(),
	"VSync": func(): _apply_vsync(),
	"Refresh Rate": func(): _apply_refresh_rate(),
}

func _ready() -> void:
	# Move window to the primary display on startup
	current_display = DisplayServer.get_primary_screen()
	DisplayServer.window_set_current_screen(current_display)

	# Populate all dropdowns first (so items exist before we try to select them)
	_populate_displays()
	_build_resolutions_by_aspect()
	_populate_aspect_ratios()
	_set_defaults_from_display()
	_populate_window_modes()
	_populate_vsync_options()
	_populate_refresh_rates()

	# Try to load saved settings — if no file exists, keep defaults
	var loaded := _load_settings()

	if not loaded:
		# Apply defaults: VSync off
		vsync_enabled = false
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	for i in graphics_buttons:
		if i not in ["Display", "Resolution", "Aspect Ratio", "Window Mode", "VSync", "Refresh Rate"]:
			if not loaded:
				graphics_buttons[i].select(graphics_buttons[i].item_count - 1)
		graphics_buttons[i].item_selected.connect(_on_graphics_change.bind(i))

	# Save settings when the options menu becomes invisible
	visibility_changed.connect(_on_visibility_changed)

# ──────────────────────────────────────────────
#  SAVE / LOAD SETTINGS
# ──────────────────────────────────────────────

func _get_current_settings() -> Dictionary:
	var settings := {}
	for key in graphics_buttons:
		settings[key] = graphics_buttons[key].selected
	settings["current_display"] = current_display
	return settings

func _save_settings() -> void:
	var settings := _get_current_settings()
	var json_string := JSON.stringify(settings, "\t")
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()
		print("Settings saved to: ", SETTINGS_PATH)
	else:
		print("Failed to save settings: ", FileAccess.get_open_error())

func _load_settings() -> bool:
	if not FileAccess.file_exists(SETTINGS_PATH):
		print("No settings file found, using defaults.")
		return false

	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not file:
		print("Failed to open settings file: ", FileAccess.get_open_error())
		return false

	var json_string := file.get_as_text()
	file.close()

	var json := JSON.new()
	var error := json.parse(json_string)
	if error != OK:
		print("Failed to parse settings JSON: ", json.get_error_message())
		return false

	var settings : Dictionary = json.data
	if typeof(settings) != TYPE_DICTIONARY:
		print("Settings file has invalid format.")
		return false

	# Apply saved display first (so resolutions rebuild for the right monitor)
	if settings.has("current_display"):
		var saved_display : int = int(settings["current_display"])
		if saved_display < DisplayServer.get_screen_count():
			current_display = saved_display
			DisplayServer.window_set_current_screen(current_display)
			graphics_buttons["Display"].select(current_display)
			_build_resolutions_by_aspect()
			_populate_aspect_ratios()
			_set_defaults_from_display()
			_populate_refresh_rates()

	# Apply saved aspect ratio first so resolutions populate correctly
	if settings.has("Aspect Ratio"):
		var ar_index : int = int(settings["Aspect Ratio"])
		var ar_btn := graphics_buttons["Aspect Ratio"]
		if ar_index >= 0 and ar_index < ar_btn.item_count:
			ar_btn.select(ar_index)
			_populate_resolutions_for_aspect(ar_btn.get_item_text(ar_index))

	# Apply all other saved selections
	for key in settings:
		if key == "current_display" or key == "Aspect Ratio":
			continue
		if not graphics_buttons.has(key):
			continue
		var btn := graphics_buttons[key]
		var saved_index : int = int(settings[key])
		if saved_index >= 0 and saved_index < btn.item_count:
			btn.select(saved_index)

	# Now apply all the settings so they actually take effect
	_apply_vsync()
	_apply_refresh_rate()
	_apply_window_mode() # This also calls _apply_resolution() for windowed mode

	print("Settings loaded from: ", SETTINGS_PATH)
	return true

func _on_visibility_changed() -> void:
	if not visible:
		_save_settings()

# ──────────────────────────────────────────────
#  DISPLAY DETECTION
# ──────────────────────────────────────────────

func _populate_displays() -> void:
	var btn := graphics_buttons["Display"]
	btn.clear()
	var screen_count := DisplayServer.get_screen_count()
	for i in screen_count:
		var _size := DisplayServer.screen_get_size(i)
		var primary_tag := " (Primary)" if i == DisplayServer.get_primary_screen() else ""
		btn.add_item("Display %d (%dx%d)%s" % [i + 1, _size.x, _size.y, primary_tag], i)
	btn.select(current_display)

# ──────────────────────────────────────────────
#  RESOLUTION & ASPECT RATIO POPULATION
# ──────────────────────────────────────────────

func _build_resolutions_by_aspect() -> void:
	var screen_size := DisplayServer.screen_get_size(current_display)
	resolutions_by_aspect.clear()
	all_resolutions.clear()

	var native_ratio := _snap_to_aspect_ratio(screen_size.x, screen_size.y)
	resolutions_by_aspect[native_ratio] = [screen_size]
	all_resolutions.append(screen_size)

	for res in COMMON_RESOLUTIONS:
		if res.x <= screen_size.x and res.y <= screen_size.y and res != screen_size:
			var ratio_str := _snap_to_aspect_ratio(res.x, res.y)
			if not resolutions_by_aspect.has(ratio_str):
				resolutions_by_aspect[ratio_str] = []
			resolutions_by_aspect[ratio_str].append(res)
			all_resolutions.append(res)

func _populate_aspect_ratios() -> void:
	var ar_btn := graphics_buttons["Aspect Ratio"]
	ar_btn.clear()
	for ratio_key in resolutions_by_aspect.keys():
		ar_btn.add_item(ratio_key)

func _populate_resolutions_for_aspect(ratio_str: String) -> void:
	var btn := graphics_buttons["Resolution"]
	btn.clear()
	if resolutions_by_aspect.has(ratio_str):
		for res in resolutions_by_aspect[ratio_str]:
			btn.add_item("%dx%d" % [res.x, res.y])
	if btn.item_count > 0:
		btn.select(0)

func _set_defaults_from_display() -> void:
	var screen_size := DisplayServer.screen_get_size(current_display)
	var native_ratio := _snap_to_aspect_ratio(screen_size.x, screen_size.y)

	var ar_btn := graphics_buttons["Aspect Ratio"]
	for i in ar_btn.item_count:
		if ar_btn.get_item_text(i) == native_ratio:
			ar_btn.select(i)
			break

	_populate_resolutions_for_aspect(native_ratio)
	var res_btn := graphics_buttons["Resolution"]
	var native_str := "%dx%d" % [screen_size.x, screen_size.y]
	for i in res_btn.item_count:
		if res_btn.get_item_text(i) == native_str:
			res_btn.select(i)
			break

# ────────────────────────────────────────────���─
#  WINDOW MODE (OptionButton: Windowed / Fullscreen / Borderless)
# ──────────────────────────────────────────────

func _populate_window_modes() -> void:
	var btn := graphics_buttons["Window Mode"]
	btn.clear()
	for mode_name in WINDOW_MODE_NAMES:
		btn.add_item(mode_name)
	btn.select(0)

func _apply_window_mode() -> void:
	var btn := graphics_buttons["Window Mode"]
	var selected_text := btn.get_item_text(btn.selected)

	match selected_text:
		"Windowed":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			_apply_resolution()
			_set_resolution_controls_enabled(true)
		"Fullscreen":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			_set_resolution_controls_enabled(false)
		"Borderless Windowed":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			var screen_size := DisplayServer.screen_get_size(current_display)
			var screen_pos := DisplayServer.screen_get_position(current_display)
			DisplayServer.window_set_size(screen_size)
			DisplayServer.window_set_position(screen_pos)
			_set_resolution_controls_enabled(false)

	print("Window mode: ", selected_text)

func _set_resolution_controls_enabled(enabled: bool) -> void:
	graphics_buttons["Resolution"].disabled = !enabled
	graphics_buttons["Aspect Ratio"].disabled = !enabled

# ──────────────────────────────────────────────
#  VSYNC (OptionButton: On / Off / Adaptive / Mailbox)
# ──────────────────────────────────────────────

func _populate_vsync_options() -> void:
	var btn := graphics_buttons["VSync"]
	btn.clear()
	btn.add_item("On")
	btn.add_item("Off")
	btn.add_item("Adaptive")
	btn.add_item("Triple buffer")
	btn.select(1)

func _apply_vsync() -> void:
	var btn := graphics_buttons["VSync"]
	var selected_text := btn.get_item_text(btn.selected)

	match selected_text:
		"On":
			vsync_enabled = true
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		"Off":
			vsync_enabled = false
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		"Adaptive":
			vsync_enabled = true
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ADAPTIVE)
		"Triple buffer":
			vsync_enabled = true
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)

	print("VSync: ", selected_text)

# ──────────────────────────────────────────────
#  REFRESH RATE LIMITER (OptionButton)
# ──────────────────────────────────────────────

func _populate_refresh_rates() -> void:
	var btn := graphics_buttons["Refresh Rate"]
	btn.clear()

	btn.add_item("Unlimited")

	var native_rate := DisplayServer.screen_get_refresh_rate(current_display)
	if native_rate <= 0:
		native_rate = 60.0

	for rate in REFRESH_RATE_OPTIONS:
		if rate <= int(native_rate):
			btn.add_item("%d Hz" % rate)

	var native_int := int(native_rate)
	var has_native := false
	for rate in REFRESH_RATE_OPTIONS:
		if rate == native_int:
			has_native = true
			break
	if not has_native and native_int > 0:
		btn.add_item("%d Hz (Native)" % native_int)

	btn.select(0)

func _apply_refresh_rate() -> void:
	var btn := graphics_buttons["Refresh Rate"]
	var text := btn.get_item_text(btn.selected)

	if text == "Unlimited":
		Engine.max_fps = 0
		print("Refresh rate: Unlimited")
	else:
		var fps := int(text.split(" ")[0])
		Engine.max_fps = fps
		print("Refresh rate capped to: %d FPS" % fps)

# ──────────────────────────────────────────────
#  APPLYING DISPLAY SETTINGS
# ──────────────────────────────────────────────

func _apply_display() -> void:
	var idx := graphics_buttons["Display"].selected
	if idx >= DisplayServer.get_screen_count():
		idx = 0
		graphics_buttons["Display"].select(0)
	current_display = idx
	DisplayServer.window_set_current_screen(idx)
	_build_resolutions_by_aspect()
	_populate_aspect_ratios()
	_set_defaults_from_display()
	_populate_refresh_rates()
	_apply_resolution()
	print("Switched to display: ", display_selected)

func _apply_resolution() -> void:
	var text := resolution
	if text.is_empty():
		return
	var parts := text.split("x")
	if parts.size() != 2:
		return
	var w := int(parts[0])
	var h := int(parts[1])
	DisplayServer.window_set_size(Vector2i(w, h))
	var screen_pos := DisplayServer.screen_get_position(current_display)
	var screen_size := DisplayServer.screen_get_size(current_display)
	var win_pos := screen_pos + (screen_size - Vector2i(w, h)) / 2
	DisplayServer.window_set_position(win_pos)

	var new_ratio := _snap_to_aspect_ratio(w, h)
	var ar_btn := graphics_buttons["Aspect Ratio"]
	if ar_btn.get_item_text(ar_btn.selected) != new_ratio:
		for i in ar_btn.item_count:
			if ar_btn.get_item_text(i) == new_ratio:
				ar_btn.select(i)
				break
	print("Resolution set to: %dx%d" % [w, h])

func _apply_aspect_ratio() -> void:
	var ratio_str := aspect_ratio
	_populate_resolutions_for_aspect(ratio_str)
	_apply_resolution()
	print("Aspect ratio set to: ", ratio_str)

# ──────────────────────────────────────────────
#  HELPERS
# ──────────────────────────────────────────────

func _snap_to_aspect_ratio(w: int, h: int) -> String:
	var actual_ratio := float(w) / float(h)
	var best_name := ""
	var best_diff := 999.0

	for ratio_name in STANDARD_ASPECT_RATIOS:
		var diff := absf(actual_ratio - STANDARD_ASPECT_RATIOS[ratio_name])
		if diff < best_diff:
			best_diff = diff
			best_name = ratio_name

	if best_diff < STANDARD_ASPECT_RATIOS[best_name] * 0.05:
		return best_name
	else:
		var d := _gcd(w, h)
		return "%d:%d" % [w / d, h / d]

func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := b
		b = a % b
		a = t
	return a

# ──────────────────────────────────────────────
#  GENERIC CALLBACK & TAB SWITCHING
# ──────────────────────────────────────────────

func _on_graphics_change(_index: int, _name: String) -> void:
	graphics_funcs[_name].call()

func _on_graphics_pressed() -> void:
	current_tab = "Display"
func _on_controls_pressed() -> void:
	current_tab = "Controls"
func _on_audio_pressed() -> void:
	current_tab = "Audio"
