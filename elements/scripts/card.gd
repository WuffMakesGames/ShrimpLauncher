class_name LauncherCard extends ReebooCardTilt

@export var showOverlay := true

@export var labelTitle: Label
@export var labelPlaytime: Label

@export_group("Overlay")
@export_range(0, 1, 0.025) var overlayVisiblity = 0.0
@export var overlayMaterial: ShaderMaterial

@onready var icon := $SubViewport/Icon
@onready var indicator := $SubViewport/Icon/Indicator
@onready var overlay := $SubViewport/Icon/Overlay

var app: AppInstance

func _ready() -> void:
	super()
	icon.material = overlayMaterial.duplicate()

func _process(delta: float) -> void:
	super(delta)
	z_index = 10 if is_hovered else 0
	
	# Update texture
	if app: icon.texture = app.texture
	
	# Update element visiblity
	overlay.visible = showOverlay
	indicator.visible = showOverlay
	updateOverlay()

func updateOverlay() -> void:
	if not showOverlay: return
	
	# Animate overlay
	icon.material.set_shader_parameter("hover", overlayVisiblity)
	overlay.modulate.a = overlayVisiblity
	
	# Update values
	if not app: return
	
	# Set labels
	labelTitle.text = app.title
	labelPlaytime.text = app.getTimeFormatted()
	
	# Update indicator
	indicator.visible = Launcher.appIsRunning(app)
	indicator.rotation_degrees += 2
