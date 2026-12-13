extends Node

enum InputMode { MOUSE, KEYBOARD, GAMEPAD, TOUCH }

@export var Icons: Dictionary[String, Texture2D]

var inputMode := InputMode.MOUSE

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		inputMode = InputMode.GAMEPAD
	elif event is InputEventScreenTouch:
		inputMode = InputMode.TOUCH
	elif event is InputEventKey:
		inputMode = InputMode.KEYBOARD
	elif event is InputEventMouse:
		inputMode = InputMode.MOUSE
	
## Returns whether the current input mode is InputMode.MOUSE
func isMouseActive() -> bool:
	return inputMode == InputMode.MOUSE

## Returns whether the current input mode is InputMode.GAMEPAD
func isGamepadActive() -> bool:
	return inputMode == InputMode.GAMEPAD

## Returns whether the current input mode is InputMode.TOUCH
func isTouchActive() -> bool:
	return inputMode == InputMode.TOUCH

## Returns whether the current input mode is InputMode.KEYBOARD
func isKeyboardActive() -> bool:
	return inputMode == InputMode.KEYBOARD
