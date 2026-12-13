extends Container

# Export
@export var context: AppContext
@export var properties: Window

@export var card: LauncherCard
@export var icon_material: ShaderMaterial

# Variables
var hover: float = 0.0
var update_icon := true

var tween: Tween
var instance: AppInstance

# Process
func _ready() -> void:
	
	# Hide children
	context.hide()
	properties.hide()
	
	# Signals
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	focus_entered.connect(_on_mouse_entered)
	focus_exited.connect(_on_mouse_exited)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	if not instance: return
	
	# Enable pass-through when dragging instance
	var dragging = get_viewport().gui_get_drag_data()
	mouse_filter = Control.MOUSE_FILTER_IGNORE if dragging is AppInstance else Control.MOUSE_FILTER_PASS
	
	# Update card
	card.app = instance
	card.overlayVisiblity = hover
	
	# Set icon
	if update_icon:
		instance.fetch_texture()
		update_icon = false
	
	# Animate border
	%Border.modulate = Color(0.157, 0.592, 1.0).lerp(Color(0.616, 0.797, 1.0), 0.5 + sin(Time.get_ticks_msec()/200.0)*0.5)
	%Border.visible = not Global.isMouseActive() and has_focus()

func _gui_input(event: InputEvent) -> void:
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
	$Card.set_hovered(Global.isMouseActive())

func _on_mouse_exited() -> void:
	if tween: tween.kill()
	tween = create_tween()
	tween.tween_property(self, "hover", 0.0, 0.1)
	$Card.set_hovered(false)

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
	var preview := card.duplicate()
	preview.showOverlay = false
	preview.custom_minimum_size.x = 100
	set_drag_preview(preview)
	return instance
