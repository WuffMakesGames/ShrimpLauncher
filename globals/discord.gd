extends Node

# Process ================================================================
func _ready() -> void:	
	DiscordRPC.app_id = 1161745725659549786
	setBrowsing()
	print(DiscordRPC.get_current_user())

# Methods ================================================================
func getTimestamp() -> int:
	return int(Time.get_unix_time_from_system())

func setApplication(app: AppInstance) -> void:
	DiscordRPC.details = ""
	DiscordRPC.state = str("Playing ", app.title)
	DiscordRPC.start_timestamp = getTimestamp()
	DiscordRPC.refresh()

func setBrowsing():
	DiscordRPC.details = ""
	DiscordRPC.state = "Looking for something to play"
	DiscordRPC.start_timestamp = getTimestamp()
	DiscordRPC.refresh()
