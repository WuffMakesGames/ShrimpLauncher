extends Container

# Export
@export var icon: TextureRect
@export var overlay: PanelContainer
@export var indicator: CanvasItem

@export var context: AppContext
@export var properties: Window

@export var icon_material: ShaderMaterial

@export_group("Inputs")
@export var label_title: Label
@export var label_time: Label

# Variables
var hover: float = 0.0
var border_active: bool = false

var tween: Tween
var instance: AppInstance
var update_icon: bool = true

# Process
func _ready() -> void:
	icon.material = icon_material.duplicate()
	
	# Hide children
	context.hide()
	properties.hide()
	
	# Signals
	$Card.hovered.connect(_on_mouse_entered)
	$Card.unhovered.connect(_on_mouse_exited)
	focus_entered.connect(_on_mouse_entered)
	focus_exited.connect(_on_mouse_exited)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	if not instance: return
	
	# Enable pass-through when dragging instance
	var dragging = get_viewport().gui_get_drag_data()
	mouse_filter = Control.MOUSE_FILTER_IGNORE if dragging is AppInstance else Control.MOUSE_FILTER_STOP
	
	# Update indicator
	indicator.visible = Launcher.appIsRunning(instance)
	indicator.rotation_degrees += 2
	
	# Set labels
	label_title.text = instance.title
	label_time.text = instance.getTimeFormatted()
	
	# Set icon
	if update_icon:
		instance.fetch_texture()
		update_icon = false
	icon.texture = instance.texture
	
	# Animate item
	icon.material.set_shader_parameter("hover", hover)
	overlay.modulate.a = hover
	
	# Animate border
	%Border.modulate = Color(0.157, 0.592, 1.0).lerp(Color(0.616, 0.797, 1.0), 0.5 + sin(Time.get_ticks_msec()/200.0)*0.5)
	%Border.visible = border_active

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse: border_active = false
	else: border_active = true
	
	# Mouse buttons
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click:
				Launcher.createProcess(instance)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			open_popup()
			grab_focus()
	
	# Inputs
	if event.is_action_pressed("ui_accept"):
		Launcher.createProcess(instance)

# Methods
func open_popup():
	context.init(instance);
	context.show()
	
	# Reposition context menu
	var viewport = get_viewport()
	var rect = Rect2i(viewport.get_mouse_position(), context.size)
	context.position = rect.position.clamp(Vector2.ZERO, viewport.size - rect.size)
	
# Signals
func _on_mouse_entered() -> void:
	if tween: tween.kill()
	tween = create_tween()
	tween.tween_property(self, "hover", 1.0, 0.1)

func _on_mouse_exited() -> void:
	if tween: tween.kill()
	tween = create_tween()
	tween.tween_property(self, "hover", 0.0, 0.1)

func _on_file_cover_file_selected(path: String) -> void:
	instance.icon_path = path
	instance.save_config()
	update_icon = true

func _on_popup_menu_id_pressed(id: int) -> void:
	if id == context.PROPERTIES: properties.open(instance)
	elif id == context.COVER: $FileCover.show()
	elif id == context.LAUNCH: Launcher.createProcess(instance)
	elif id == context.STOP: Launcher.stopProcess(instance)

func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview: Control = icon.duplicate()
	for child in preview.get_children(): preview.remove_child(child)
	preview.custom_minimum_size.x = 100
	
	set_drag_preview(preview)
	return instance
