extends Control

@export var background : ColorRect
@export var elements : Dictionary[String, Control]
@export var graphics_buttons : Dictionary[String, OptionButton]
@export var sharpness_slider : HSlider
@export var sharpness_label : Label
@export var controls_tab_button : Button

# Audio Exports
@export var audio_sliders : Dictionary[String, HSlider]
@export var audio_labels : Dictionary[String, Label]

# ──────────────────────────────────────────────
#  CONFIGURATION
# ──────────────────────────────────────────────

const THEME_PATH := "res://Themes/UI-default.tres"
const AUDIO_BUSES : Array[String] = ["Master", "Music", "Sound", "Voicelines"]

# Define the Input Actions you want to appear in the menu.
const INPUT_ACTIONS : Dictionary = {
	"up_forward": "Move Forward",
	"down_back": "Move Backward",
	"left": "Move Left",
	"right": "Move Right",
	"jump": "Jump",
	"dash": "Dash",
	"lock on": "Lock on",
	"change lock on": "Change lock on",
	"attack": "Primary attack",
	"attack secondary": "Secondary attack",
	"switch primary": "Switch primary",
	"switch secondary": "Switch secondary",
	"equip weapon": ["Equip Sword", "Equip Spear", "Equip Axe"],
	"two hand": "Two hand primary",
	"wendigo": "Wendigo mode",
	"special stance": "Special stance"
}
var first_remap_button : Button = null

# ──────────────────────────────────────────────
#  VARIABLES
# ──────────────────────────────────────────────

# FIXED: Brute-force visibility update to prevent ghosting/desyncs
var current_tab = "Display":
	set(value):
		current_tab = value
		# Wait until ready to avoid errors during initialization
		if not is_node_ready(): 
			return
		
		# Loop through ALL tabs to ensure only the selected one is visible
		for key in elements:
			if elements[key]:
				elements[key].visible = (key == current_tab)

# Stored data for resolution/aspect ratio logic
var resolutions_by_aspect : Dictionary = {}
var all_resolutions : Array[Vector2i] = []
var current_display : int = 0
var vsync_enabled : bool = false

# Remapping variables
var action_being_remapped : String = ""
var index_being_remapped : int = -1
var button_being_remapped : Button = null

# Confirmation Popup Reference
var reset_confirmation_overlay : Control = null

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
	Vector2i(2880, 1800),
	Vector2i(2560, 1600),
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

# FSR 2.2 quality presets
const FSR_QUALITY_PRESETS : Dictionary = {
	"Quality": 0.77,
	"Balanced": 0.67,
	"Performance": 0.59,
	"Ultra Performance": 0.5,
}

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

const GRAPHICS_PRESET_KEYS : Array[String] = ["Lighting", "Shadows", "Textures", "Reflections"]

# Functions for changing settings
@onready var graphics_funcs = {
	"Preset": func(): _apply_preset(),
	"Lighting": func(): _check_custom_preset(),
	"Reflections": func(): _check_custom_preset(),
	"Shadows": func(): _check_custom_preset(),
	"Textures": func(): _check_custom_preset(),
	"Display": func(): _apply_display(),
	"Resolution": func(): _apply_resolution(),
	"Aspect Ratio": func(): _apply_aspect_ratio(),
	"Window Mode": func(): _apply_window_mode(),
	"VSync": func(): _apply_vsync(),
	"Refresh Rate": func(): _apply_refresh_rate(),
	"Upscaling": func(): _apply_upscaling(),
	"Upscaling Quality": func(): _apply_upscaling_quality(),
}

func _ready() -> void:
	if global_script.in_main_menu:
		background.visible = true
	else:
		background.visible = false
	
	# Move window to the primary display on startup
	current_display = DisplayServer.get_primary_screen()
	DisplayServer.window_set_current_screen(current_display)
	
	# Setup UI parts
	_populate_displays()
	_build_resolutions_by_aspect()
	_populate_aspect_ratios()
	_set_defaults_from_display()
	_populate_window_modes()
	_populate_vsync_options()
	_populate_refresh_rates()
	_populate_upscaling_options()
	_populate_upscaling_quality()
	_setup_sharpness_slider()
	
	_setup_controls_tab()
	_setup_audio()
	_create_reset_confirmation_ui() 

	# Force update the visible tab to ensure clean state
	self.current_tab = current_tab

	# Try to load saved settings
	var loaded := _load_settings()

	if not loaded:
		vsync_enabled = false
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	for i in graphics_buttons:
		if i not in ["Display", "Resolution", "Aspect Ratio", "Window Mode", "VSync", "Refresh Rate", "Upscaling", "Upscaling Quality"]:
			if not loaded:
				graphics_buttons[i].select(graphics_buttons[i].item_count - 1)
		graphics_buttons[i].item_selected.connect(_on_graphics_change.bind(i))

	# Save settings when the options menu becomes invisible
	visibility_changed.connect(_on_visibility_changed)

func _input(event: InputEvent) -> void:
	# 1. Handle Confirmation Popup Input Priority
	if reset_confirmation_overlay and reset_confirmation_overlay.visible:
		if event.is_action_pressed("ui_accept"): 
			get_viewport().set_input_as_handled()
			_on_reset_confirm_pressed()
			return
		elif event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			_on_reset_cancel_pressed()
			return
		return

	# 2. Handle Key Remapping
	if action_being_remapped != "" and button_being_remapped != null:
		if event is InputEventKey or (event is InputEventMouseButton and event.pressed):
			
			if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_ESCAPE):
				get_viewport().set_input_as_handled()
				_cancel_remapping()
				return

			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				pass
			
			get_viewport().set_input_as_handled()
			_finish_remapping(event)

# ──────────────────────────────────────────────
#  AUDIO LOGIC
# ──────────────────────────────────────────────

func _setup_audio() -> void:
	for bus_name in AUDIO_BUSES:
		if audio_sliders.has(bus_name):
			var slider = audio_sliders[bus_name]
			slider.min_value = 0
			slider.max_value = 100
			slider.step = 1
			
			var bus_idx = AudioServer.get_bus_index(bus_name)
			if bus_idx != -1:
				var db = AudioServer.get_bus_volume_db(bus_idx)
				var linear = db_to_linear(db) * 100
				if AudioServer.is_bus_mute(bus_idx):
					linear = 0.0
				
				slider.value = linear
				_update_audio_label(bus_name, linear)
			
			if not slider.value_changed.is_connected(_on_audio_slider_changed):
				slider.value_changed.connect(_on_audio_slider_changed.bind(bus_name))

func _on_audio_slider_changed(value: float, bus_name: String) -> void:
	_update_audio_label(bus_name, value)
	var bus_idx = AudioServer.get_bus_index(bus_name)
	if bus_idx != -1:
		if value <= 0:
			AudioServer.set_bus_mute(bus_idx, true)
		else:
			AudioServer.set_bus_mute(bus_idx, false)
			var db = linear_to_db(value / 100.0)
			AudioServer.set_bus_volume_db(bus_idx, db)

func _update_audio_label(bus_name: String, value: float) -> void:
	if audio_labels.has(bus_name):
		audio_labels[bus_name].text = str(int(value))

# ──────────────────────────────────────────────
#  CONTROLS TAB LOGIC
# ──────────────────────────────────────────────

func _setup_controls_tab() -> void:
	var tab_root = elements["Controls"]
	
	for child in tab_root.get_children():
		child.queue_free()
	
	var custom_theme = load(THEME_PATH)
	
	var scroll = ScrollContainer.new()
	scroll.name = "ControlsScroll"
	scroll.theme = custom_theme
	scroll.anchor_left = 0.08
	scroll.anchor_top = 0.1
	scroll.anchor_right = 0.92
	scroll.anchor_bottom = 1.0
	tab_root.add_child(scroll)
	
	var grid = GridContainer.new()
	grid.name = "ControlsGrid"
	grid.theme = custom_theme
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	for action_name in INPUT_ACTIONS:
		var raw_value = INPUT_ACTIONS[action_name]
		if raw_value is Array:
			for i in range(raw_value.size()):
				var readable_name = raw_value[i]
				_create_control_row(grid, custom_theme, action_name, readable_name, i)
		elif raw_value is String:
			_create_control_row(grid, custom_theme, action_name, raw_value, 0)
	
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(spacer)
	
	var reset_btn = Button.new()
	reset_btn.name = "Btn_ResetControls"
	reset_btn.theme = custom_theme
	reset_btn.text = "Reset to Default"
	reset_btn.size_flags_horizontal = Control.SIZE_SHRINK_END 
	reset_btn.custom_minimum_size = Vector2(200, 0) 
	reset_btn.pressed.connect(_on_reset_controls_pressed)
	grid.add_child(reset_btn)
	
	if controls_tab_button and first_remap_button:
		controls_tab_button.focus_neighbor_bottom = controls_tab_button.get_path_to(first_remap_button)
		first_remap_button.focus_neighbor_top = first_remap_button.get_path_to(controls_tab_button)

func _create_control_row(parent: Control, _theme: Theme, action_name: String, readable_name: String, event_index: int) -> void:
	var lbl = Label.new()
	lbl.text = readable_name
	lbl.theme = _theme
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(lbl)
	
	var btn = Button.new()
	btn.name = "Btn_" + action_name + "_" + str(event_index)
	btn.theme = _theme
	btn.text = _get_input_text(action_name, event_index)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END 
	btn.custom_minimum_size = Vector2(200, 0) 
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.pressed.connect(_on_remap_button_pressed.bind(action_name, event_index, btn))
	parent.add_child(btn)
	if first_remap_button == null:
		first_remap_button = btn
		btn.visibility_changed.connect(_on_first_remap_button_visibility_changed)

func _get_clean_event_text(event: InputEvent) -> String:
	var txt = event.as_text()
	txt = txt.replace(" (Physical)", "")
	txt = txt.replace(" - Physical", "")
	txt = txt.replace("Physical", "")
	txt = txt.trim_suffix(" -")
	txt = txt.trim_suffix("-")
	return txt.strip_edges()

func _get_input_text(action_name: String, index: int) -> String:
	var events = InputMap.action_get_events(action_name)
	if events.size() > index:
		return _get_clean_event_text(events[index])
	return "Unbound"

func _on_remap_button_pressed(action_name: String, index: int, btn: Button) -> void:
	if action_being_remapped != "":
		_cancel_remapping()
	action_being_remapped = action_name
	index_being_remapped = index
	button_being_remapped = btn
	btn.text = "Press any key..."
	btn.release_focus()

func _finish_remapping(event: InputEvent) -> void:
	var events = InputMap.action_get_events(action_being_remapped)
	while events.size() <= index_being_remapped:
		events.append(event)
	events[index_being_remapped] = event
	
	InputMap.action_erase_events(action_being_remapped)
	for e in events:
		InputMap.action_add_event(action_being_remapped, e)
		
	button_being_remapped.text = _get_clean_event_text(event)
	action_being_remapped = ""
	index_being_remapped = -1
	button_being_remapped = null

func _cancel_remapping() -> void:
	if button_being_remapped:
		button_being_remapped.text = _get_input_text(action_being_remapped, index_being_remapped)
	action_being_remapped = ""
	index_being_remapped = -1
	button_being_remapped = null

# ──────────────────────────────────────────────
#  RESET CONFIRMATION POPUP
# ──────────────────────────────────────────────

func _create_reset_confirmation_ui() -> void:
	var custom_theme = load(THEME_PATH)
	
	reset_confirmation_overlay = ColorRect.new()
	reset_confirmation_overlay.name = "ResetOverlay"
	reset_confirmation_overlay.color = Color(0, 0, 0, 0.6)
	reset_confirmation_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	reset_confirmation_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	reset_confirmation_overlay.visible = false
	reset_confirmation_overlay.z_index = 10 
	add_child(reset_confirmation_overlay)
	
	var center_cont = CenterContainer.new()
	center_cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_cont.mouse_filter = Control.MOUSE_FILTER_IGNORE 
	reset_confirmation_overlay.add_child(center_cont)
	
	var panel = PanelContainer.new()
	panel.theme = custom_theme
	center_cont.add_child(panel)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	vbox.custom_minimum_size = Vector2(300, 100)
	panel.add_child(vbox)
	
	var lbl = Label.new()
	lbl.text = "Reset all controls to default?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.theme = custom_theme
	vbox.add_child(lbl)
	
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 100)
	vbox.add_child(hbox)
	
	var btn_yes = Button.new()
	btn_yes.text = "Yes"
	btn_yes.custom_minimum_size = Vector2(80, 0)
	btn_yes.theme = custom_theme
	btn_yes.pressed.connect(_on_reset_confirm_pressed)
	hbox.add_child(btn_yes)
	
	var btn_no = Button.new()
	btn_no.text = "No"
	btn_no.custom_minimum_size = Vector2(80, 0)
	btn_no.theme = custom_theme
	btn_no.pressed.connect(_on_reset_cancel_pressed)
	hbox.add_child(btn_no)

func _on_reset_controls_pressed() -> void:
	if reset_confirmation_overlay:
		reset_confirmation_overlay.visible = true

func _on_reset_confirm_pressed() -> void:
	InputMap.load_from_project_settings()
	_refresh_controls_ui()
	_save_settings()
	if reset_confirmation_overlay:
		reset_confirmation_overlay.visible = false

func _on_reset_cancel_pressed() -> void:
	if reset_confirmation_overlay:
		reset_confirmation_overlay.visible = false

# ──────────────────────────────────────────────
#  SAVE / LOAD SETTINGS
# ──────────────────────────────────────────────

func _get_current_settings() -> Dictionary:
	var settings := {}
	
	# Graphics
	for key in graphics_buttons:
		settings[key] = graphics_buttons[key].selected
	settings["current_display"] = current_display
	settings["sharpness"] = sharpness_slider.value
	
	# Audio
	var audio_data = {}
	for bus in AUDIO_BUSES:
		if audio_sliders.has(bus):
			audio_data[bus] = audio_sliders[bus].value
	settings["audio"] = audio_data
	
	# Controls
	var controls_data = {}
	for action in INPUT_ACTIONS:
		var events = InputMap.action_get_events(action)
		controls_data[action] = events
	settings["controls"] = var_to_str(controls_data)
	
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

	# Apply saved display first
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

	# Apply saved aspect ratio
	if settings.has("Aspect Ratio"):
		var ar_index : int = int(settings["Aspect Ratio"])
		var ar_btn := graphics_buttons["Aspect Ratio"]
		if ar_index >= 0 and ar_index < ar_btn.item_count:
			ar_btn.select(ar_index)
			_populate_resolutions_for_aspect(ar_btn.get_item_text(ar_index))

	# Apply all other graphics selections
	for key in settings:
		if key in ["current_display", "Aspect Ratio", "sharpness", "controls", "audio"]:
			continue
		if not graphics_buttons.has(key):
			continue
		var btn := graphics_buttons[key]
		var saved_index : int = int(settings[key])
		if saved_index >= 0 and saved_index < btn.item_count:
			btn.select(saved_index)

	# Apply saved sharpness
	if settings.has("sharpness"):
		sharpness_slider.value = float(settings["sharpness"])

	# Apply Audio
	if settings.has("audio"):
		var audio_data = settings["audio"]
		if audio_data is Dictionary:
			for bus in audio_data:
				if audio_sliders.has(bus):
					# This will trigger the value_changed signal and update audio server
					audio_sliders[bus].value = float(audio_data[bus])

	# Apply Controls
	if settings.has("controls"):
		var controls_data = str_to_var(settings["controls"])
		if controls_data is Dictionary:
			for action in controls_data:
				if InputMap.has_action(action):
					var saved_events = controls_data[action]
					if saved_events is Array:
						InputMap.action_erase_events(action)
						for e in saved_events:
							InputMap.action_add_event(action, e)
			_refresh_controls_ui()

	_apply_vsync()
	_apply_refresh_rate()
	_apply_upscaling()
	_apply_window_mode()

	print("Settings loaded from: ", SETTINGS_PATH)
	return true

func _refresh_controls_ui() -> void:
	var tab = elements["Controls"]
	var scroll = tab.get_node_or_null("ControlsScroll")
	if not scroll: return
	var grid = scroll.get_node_or_null("ControlsGrid")
	if not grid: return
		
	for child in grid.get_children():
		if child is Button:
			if child.name == "Btn_ResetControls":
				continue
			var parts = child.name.split("_")
			if parts.size() >= 3:
				var index = int(parts[parts.size()-1])
				var action_name_parts = parts.slice(1, parts.size()-1)
				var action_name = "_".join(action_name_parts)
				
				if INPUT_ACTIONS.has(action_name):
					child.text = _get_input_text(action_name, index)

func _on_visibility_changed() -> void:
	if visible:
		# RE-TRIGGER THE SETTER TO SHOW DISPLAY TAB AND HIDE OTHERS
		self.current_tab = "Display"
	else:
		if action_being_remapped != "":
			_cancel_remapping()
		if reset_confirmation_overlay and reset_confirmation_overlay.visible:
			reset_confirmation_overlay.visible = false
		_save_settings()
		
		# HIDE ALL TABS TO CLEAN SLATE
		for key in elements:
			if elements[key]:
				elements[key].visible = false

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

# ──────────────────────────────────────────────
#  WINDOW MODE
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
			_set_resolution_controls_enabled(true, true)
		"Fullscreen":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			_set_resolution_controls_enabled(false, false)
		"Borderless Windowed":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			var screen_size := DisplayServer.screen_get_size(current_display)
			var screen_pos := DisplayServer.screen_get_position(current_display)
			DisplayServer.window_set_size(screen_size)
			DisplayServer.window_set_position(screen_pos)
			_set_resolution_controls_enabled(false, false)

	# Re-apply upscaling so it works in any window mode
	_apply_upscaling()
	print("Window mode: ", selected_text)

func _set_resolution_controls_enabled(resolution_enabled: bool, aspect_ratio_enabled: bool) -> void:
	graphics_buttons["Resolution"].disabled = !resolution_enabled
	graphics_buttons["Aspect Ratio"].disabled = !aspect_ratio_enabled

# ──────────────────────────────────────────────
#  VSYNC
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

# ─────────────────────────────────────────���────
#  REFRESH RATE LIMITER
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
#  UPSCALING (FSR 2.2)
# ──────────────────────────────────────────────

func _populate_upscaling_options() -> void:
	var btn := graphics_buttons["Upscaling"]
	btn.clear()
	btn.add_item("Off")
	btn.add_item("FSR 2.2")
	btn.select(0) # Default off

func _populate_upscaling_quality() -> void:
	var btn := graphics_buttons["Upscaling Quality"]
	btn.clear()
	for preset_name in FSR_QUALITY_PRESETS:
		btn.add_item(preset_name)
	btn.select(0) # Default to Quality
	# Disabled by default since upscaling starts off
	btn.disabled = true

func _setup_sharpness_slider() -> void:
	sharpness_slider.min_value = 0.0
	sharpness_slider.max_value = 2.0
	sharpness_slider.step = 0.1
	sharpness_slider.value = 0.0
	sharpness_slider.editable = false # Disabled by default since upscaling starts off
	sharpness_label.text = "0.0"
	sharpness_slider.value_changed.connect(_on_sharpness_changed)

func _apply_upscaling() -> void:
	var btn := graphics_buttons["Upscaling"]
	var selected_text := btn.get_item_text(btn.selected)
	var viewport := get_viewport()

	if selected_text == "FSR 2.2":
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		_apply_upscaling_quality()
		viewport.fsr_sharpness = sharpness_slider.value
		_set_upscaling_controls_enabled(true)
		print("Upscaling: FSR 2.2 enabled")
	else:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = 1.0
		viewport.fsr_sharpness = 0.0
		_set_upscaling_controls_enabled(false)
		print("Upscaling: Off (native rendering)")

func _apply_upscaling_quality() -> void:
	var btn := graphics_buttons["Upscaling Quality"]
	var selected_text := btn.get_item_text(btn.selected)
	var viewport := get_viewport()

	# Only apply if upscaling is actually on
	var upscaling_btn := graphics_buttons["Upscaling"]
	if upscaling_btn.get_item_text(upscaling_btn.selected) != "FSR 2.2":
		return

	if FSR_QUALITY_PRESETS.has(selected_text):
		viewport.scaling_3d_scale = FSR_QUALITY_PRESETS[selected_text]
		print("Upscaling quality: %s (%.0f%%)" % [selected_text, FSR_QUALITY_PRESETS[selected_text] * 100])

func _on_sharpness_changed(value: float) -> void:
	sharpness_label.text = "%.1f" % value
	var upscaling_btn := graphics_buttons["Upscaling"]
	if upscaling_btn.get_item_text(upscaling_btn.selected) == "FSR 2.2":
		get_viewport().fsr_sharpness = value
		print("Sharpness: %.1f" % value)

func _set_upscaling_controls_enabled(enabled: bool) -> void:
	graphics_buttons["Upscaling Quality"].disabled = !enabled
	sharpness_slider.editable = enabled
	sharpness_label.modulate.a = 1.0 if enabled else 0.5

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

	var window_mode := graphics_buttons["Window Mode"]
	var mode_text := window_mode.get_item_text(window_mode.selected)

	if mode_text == "Windowed":
		DisplayServer.window_set_size(Vector2i(w, h))
		var screen_pos := DisplayServer.screen_get_position(current_display)
		var screen_size := DisplayServer.screen_get_size(current_display)
		var win_pos := screen_pos + (screen_size - Vector2i(w, h)) / 2
		DisplayServer.window_set_position(win_pos)

	# Sync aspect ratio dropdown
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
#  Graphics settings
# ──────────────────────────────────────────────

func _apply_preset() -> void:
	var preset_btn := graphics_buttons["Preset"]
	var selected_text := preset_btn.get_item_text(preset_btn.selected)

	if selected_text == "Custom":
		# Custom means the player controls each setting individually
		print("Preset: Custom")
		return

	# Find the matching index in each sub-setting that has the same name
	for key in GRAPHICS_PRESET_KEYS:
		var btn := graphics_buttons[key]
		for i in btn.item_count:
			if btn.get_item_text(i) == selected_text:
				btn.select(i)
				break

	print("Preset: %s (applied to all graphics settings)" % selected_text)

func _check_custom_preset() -> void:
	# If the player manually changes any individual setting,
	# check if all settings still match the current preset.
	# If not, switch the preset dropdown to "Custom".
	var preset_btn := graphics_buttons["Preset"]
	var current_preset := preset_btn.get_item_text(preset_btn.selected)

	if current_preset == "Custom":
		return

	# Check if all sub-settings still match the preset name
	for key in GRAPHICS_PRESET_KEYS:
		var btn := graphics_buttons[key]
		var selected_text := btn.get_item_text(btn.selected)
		if selected_text != current_preset:
			# Mismatch — switch to Custom
			for i in preset_btn.item_count:
				if preset_btn.get_item_text(i) == "Custom":
					preset_btn.select(i)
					print("Preset: Custom (manual override)")
					return
			break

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

func _on_window_mode_visibility_changed(button_path: NodePath) -> void:
	var button: OptionButton = get_node(button_path)
	if button.is_visible_in_tree():
		button.grab_focus()

func _on_masterslider_visibility_changed(button_path: NodePath) -> void:
	var button: HSlider = get_node(button_path)
	if button.is_visible_in_tree():
		button.grab_focus()

func _on_first_remap_button_visibility_changed() -> void:
	if first_remap_button and first_remap_button.is_visible_in_tree():
		first_remap_button.grab_focus()
