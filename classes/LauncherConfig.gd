class_name LauncherConfig extends ConfigFile

func loadDefault(path: String) -> void:
	self.load(path)
	
	# Default values
	setUserPath(getUserPath())
	
	# Create default directories
	var dir = DirAccess.open(getUserPath())
	dir.make_dir("apps")
	dir.make_dir("cache")
	
func getUserPath() -> String:
	return get_value("user", "value", "user://")

func setUserPath(path: String) -> void:
	set_value("user", "path", path)
