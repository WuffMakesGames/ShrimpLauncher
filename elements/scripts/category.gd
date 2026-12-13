extends VBoxContainer

# Variables
@onready var panel: PanelContainer = $PanelContainer
@onready var dummy: Control = $PanelContainer/Dummy
@onready var list: HFlowContainer = $PanelContainer/Dummy/Items

@onready var itemPrefab: PackedScene = preload("res://elements/CategoryItem.tscn")

var panelAnimation: float = 1.0

# Process
func _process(_delta: float) -> void:
	$Label/Label.text = name
	
	panel.clip_contents = panelAnimation < 1
	list.visible = panelAnimation > 0
	
	dummy.custom_minimum_size.y = list.get_minimum_size().y * panelAnimation
	list.modulate.a = panelAnimation
	
	$SubViewport/Sprite2D.rotation_degrees = (1.0 - panelAnimation) * -90

# Methods
func add(app: AppInstance):
	var node = itemPrefab.instantiate()
	node.set_deferred("instance", app)
	list.add_child(node)
	sort()
	
func remove(app: AppInstance):
	for item in list.get_children():
		if item.instance == app:
			list.remove_child(item)
			break
	sort()

func sort():
	pass

# Drop data
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if data is AppInstance:
		if name == "Unsorted": return data.groupname != ""
		return data.groupname != name
	return false

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if data is AppInstance:
		data.groupname = "" if name=="Unsorted" else name
		data.save_config()
		Launcher.send_update()

# Signals
func _on_label_closed() -> void:
	var tween = create_tween()
	tween.tween_property(self, "panelAnimation", 0.0, 0.1).from_current()

func _on_label_opened() -> void:
	var tween = create_tween()
	tween.tween_property(self, "panelAnimation", 1.0, 0.1).from_current()
