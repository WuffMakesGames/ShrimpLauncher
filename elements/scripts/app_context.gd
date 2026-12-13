class_name AppContext extends PopupMenu

enum {
	RENAME=0, COVER=1,
	LAUNCH=10, STOP=11,
	PROPERTIES=20, GROUP=21, COPY=22, DELETE=23,
	AWARD=30,
}

func init(app: AppInstance) -> void:
	clear()
	
	# Create Heading
	add_icon_item(app.texture, app.title, 100)
	add_separator("")
	
	# Edit
	add_icon_item(Global.Icons.paint, "Set Cover", COVER)
	add_icon_item(Global.Icons.tags, "Change Group", GROUP)
	add_separator("")
	
	# Running
	add_icon_item(Global.Icons.play, "Launch", LAUNCH)
	add_icon_item(Global.Icons.x, "Stop", STOP)
	add_separator("")
	
	# Properties
	add_icon_item(Global.Icons.adjustments, "Properties", PROPERTIES)
	add_icon_item(Global.Icons.award, "Achievements", AWARD)
	add_icon_item(Global.Icons.copy, "Copy", COPY)
	add_icon_item(Global.Icons.trash, "Delete", DELETE)
	
	# Disable items
	var running := Launcher.appIsRunning(app)
	set_item_disabled(get_item_index(100), true)
	set_item_disabled(get_item_index(LAUNCH), running)
	set_item_disabled(get_item_index(STOP), not running)
	set_item_disabled(get_item_index(AWARD), app.steam_appid == 0)
	
	# Resize popup
	size = get_contents_minimum_size().max(Vector2(200, 200))
