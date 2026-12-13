class_name AppInstance extends Resource

# Instance variables
var title: String = ""
var groupname: String = ""
var icon_path: String = ""
var notes: String = ""

var playtime: float = 0
var launches: int = 0
var identifier: String = ""
var steam_appid: int = 0

var path: String = ""
var args: String = ""

# Variables
var texture: Texture2D
var default_texture: Texture2D = preload("res://assets/images/default_grid.png")

var is_dragged: bool = false
var scale: float = 1.0
var tween: Tween

## Creates an app instance with the provided details
func _init(app_title, app_group, app_icon, app_path) -> void:
	title = app_title
	groupname = app_group
	icon_path = app_icon
	path = app_path
	
	# Quick save
	identifier = uuid.v4()

#region Constructors
## Creates a new app instance from an executable file
static func create_from_executable(filename: String) -> AppInstance:
	var appname = filename.get_slice("/", filename.get_slice_count("/")-1).get_basename()
	var app = AppInstance.new(appname, "", "", filename)
	app.save_config()
	return app

## Creates and loads an app instance from a config file
static func create_from_config(filename: String) -> AppInstance:
	var app = AppInstance.new("", "", "", "")
	app.load_config(filename)
	return app


#endregion

#region Methods
func fetch_texture() -> Texture2D:
	var texture_loaded = Loader.load(icon_path)
	texture = texture_loaded if texture_loaded is Texture2D else default_texture
	return texture

func getTimeFormatted() -> String:
	if playtime < 60: return str(int(playtime), " min")
	return str(String.num(playtime/60, 1) if floor(playtime/60) < playtime/60 else int(playtime/60), " hrs")

func getTime() -> String:
	var hours := int(playtime / 60)
	var minutes := int(playtime) % 60
	var seconds := int(playtime * 60.0) % 60
	return "{0}:{1}:{2}".format([hours, minutes, seconds])

#endregion

#region File system
## Saves to a config file in /instances
func save_config():
	var config = ConfigFile.new()
	
	# Main
	config.set_value("main", "title", title)
	config.set_value("main", "group", groupname)
	config.set_value("main", "icon", icon_path)
	config.set_value("main", "steam_appid", steam_appid)
	config.set_value("main", "uid", identifier)
	
	# User
	config.set_value("user", "playtime", playtime)
	config.set_value("user", "launches", launches)
	config.set_value("user", "notes", notes)
	
	# Run
	config.set_value("run", "path", path)
	config.set_value("run", "args", args)
	
	# Save config file
	config.save(Launcher.get_instance_path(self))

## Loads from a config file
func load_config(file: String) -> void:
	var config = ConfigFile.new()
	config.load(file)
	
	# Main
	title 		= config.get_value("main", "title", "Untitled")
	groupname 	= config.get_value("main", "group", "")
	icon_path 	= config.get_value("main", "icon", "")
	identifier 	= config.get_value("main", "uid", uuid.v4())
	steam_appid = config.get_value("main", "steam_appid", 0)
	
	# User
	playtime 	= config.get_value("user", "playtime", 0)
	launches 	= config.get_value("user", "launches", 0)
	notes 		= config.get_value("user", "notes", "")
	
	# Run
	path = config.get_value("run", "path")
	args = config.get_value("run", "args")

#endregion
