extends Node
signal updated
signal process_started
signal process_ended

# Constants ==============================================================
const PATH_SETTINGS = "user://settings.cfg"
const APP_TITLE = "Shrimp Launcher"

# Variables ==============================================================
var processes: Array[AppProcess] = []
var instances: Array[AppInstance] = []
var settings: LauncherConfig = LauncherConfig.new()

# Process ================================================================
func _ready() -> void:
	loadSettings()
	loadApps()

func _process(delta: float) -> void:
	updateProcesses(delta)

# Settings ===============================================================
func loadSettings():
	settings.loadDefault(PATH_SETTINGS)
	saveSettings()

func saveSettings():
	settings.save(PATH_SETTINGS)

# Processes ==============================================================
func updateProcesses(delta: float):
	for proc in processes:
		if not proc.isRunning(): stopProcess(proc.app)
		proc.update(delta)

func createProcess(app: AppInstance) -> AppProcess:
	if appIsRunning(app): return appGetProcess(app)
	var proc := AppProcess.createProcess(app)
	if proc.pid != -1:
		processes.append(proc)
		Discord.setApplication(app)
		return proc
	return null

func stopProcess(app: AppInstance) -> void:
	var proc := appGetProcess(app)
	if not proc: return
	processes.erase(proc)
	Discord.setBrowsing()
	proc.stop()

func appGetProcess(app: AppInstance) -> AppProcess:
	for proc in processes:
		if proc.app == app: return proc
	return null

func appIsRunning(app: AppInstance) -> bool:
	var proc := appGetProcess(app)
	return proc and proc.isRunning()

# Apps ===================================================================
## Sends a signal when instances are updated
func send_update():
	call_deferred("emit_signal", "updated")

## Loads instances from a specified user directory
func loadApps():
	var dir = DirAccess.open(str(settings.getUserPath(), "apps"))
	for file in dir.get_files():
		var path = str(dir.get_current_dir(), "/", file)
		instances.append(AppInstance.create_from_config(path))
	send_update()

## Saves an instance to /instances
func get_instance_path(instance: AppInstance):
	return str(settings.getUserPath(), "apps/", instance.identifier, ".cfg")

## Adds an instance to a list
func add_instance(app: AppInstance):
	instances.append(app)
	send_update()
	
## Removes an instance from a list
func remove_instance(app: AppInstance):
	instances.erase(app)
	send_update()
