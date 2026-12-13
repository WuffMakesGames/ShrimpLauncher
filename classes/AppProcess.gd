class_name AppProcess extends Resource

var saveTimer: float = 30.0
var app: AppInstance
var pid: int

func _init(appInstance: AppInstance) -> void:
	app = appInstance

static func createProcess(appInstance: AppInstance) -> AppProcess:
	var proc := AppProcess.new(appInstance)
	proc.pid = OS.create_process(appInstance.path, appInstance.args.split(","))
	if proc.pid != -1:
		appInstance.launches += 1
		appInstance.save_config()
	prints("Creating process", appInstance.title)
	return proc

func stop():
	prints("Stopping process", app.title)
	if isRunning(): OS.kill(pid)
	app.save_config()

func update(delta: float):
	if isRunning(): app.playtime += delta / 60
	
	# Save app data occasionally
	saveTimer -= delta
	if saveTimer <= 0:
		app.save_config()
		saveTimer = 30.0

func isRunning() -> bool:
	return OS.is_process_running(pid)
	
