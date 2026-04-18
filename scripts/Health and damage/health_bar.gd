extends TextureProgressBar

@onready var health_comp = $"../../health_comp"
@export var label : Label

func _ready() -> void:
	health_comp.connect("health_change", Callable(self, "_on_health_change"))
	health_comp.connect("max_hp_change", Callable(self, "_on_max_hp_change"))

func _physics_process(delta: float) -> void:
	label.text = str(Engine.get_frames_per_second())

func _on_health_change() -> void:
	label.text = str(health_comp.health)
	value = health_comp.health

func _on_max_hp_change() -> void:
	max_value = health_comp.max_health
