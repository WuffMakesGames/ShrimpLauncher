extends Control

# Export
@export var categories: Control

# Variables
@onready var category_node: PackedScene = preload("res://elements/Category.tscn") 
var last_focused: Control

# Methods
func _ready() -> void:
	Launcher.updated.connect(_update)
	
	var window = get_window()
	window.focus_entered.connect(_on_focus_entered)
	window.focus_exited.connect(_on_focus_lost)

func _update():
	for child in categories.get_children(): child.free()
	
	# Create groups and add app instances
	var cache: Dictionary = {}
	for app: AppInstance in Launcher.instances:
		var groupname = app.groupname
		if groupname == "": groupname = "Unsorted"
		
		# Create group
		var group = cache.get(groupname)
		if not group:
			group = category_node.instantiate()
			group.set_deferred("name", groupname)
			cache.set(groupname, group)
		
		# Add app instance to group
		group.call_deferred("add", app)
	
	# Sort groups and add to list
	cache.sort()
	for group in cache.values(): categories.add_child(group)
	
	# Make last group expand
	var last_group = categories.get_child(categories.get_child_count()-1)
	if last_group: last_group.set_deferred("size_flags_vertical", Control.SIZE_EXPAND_FILL)

# Signals
func _on_add_game_pressed() -> void:
	var window := $NativeFileDialog
	window.title = "Add a Game"
	window.show()

func _on_native_file_dialog_file_selected(path: String) -> void:
	var title = path.get_slice("/", path.get_slice_count("/")-1).get_basename()
	var instance = AppInstance.new(title, "", "", path)
	Launcher.add_instance(instance)
	instance.save_config()

func _on_focus_lost() -> void:
	last_focused = get_viewport().gui_get_focus_owner()
	get_viewport().gui_release_focus()

func _on_focus_entered() -> void:
	if last_focused: last_focused.grab_focus()
