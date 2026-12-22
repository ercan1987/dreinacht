extends Node
## Eingabe: Tastatur, Gamepad und Touch laufen auf dieselben Aktionen.
const KEYS := {
	"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"atk": [KEY_J, KEY_SPACE, KEY_X], "item": [KEY_K, KEY_C], "abil": [KEY_L, KEY_SHIFT], "act": [KEY_E, KEY_ENTER],
	"bell": [KEY_B, KEY_Q], "menu": [KEY_TAB, KEY_I, KEY_ESCAPE], "cyc": [KEY_R], "full": [KEY_F], "hint": [KEY_H], "map": [KEY_M],
	"m1": [KEY_1], "m2": [KEY_2], "m3": [KEY_3], "m4": [KEY_4], "m5": [KEY_5], "m6": [KEY_6], "m7": [KEY_7], "tapa": []}
const PAD := {"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
	"atk": JOY_BUTTON_X, "act": JOY_BUTTON_A, "abil": JOY_BUTTON_B, "item": JOY_BUTTON_Y, "bell": JOY_BUTTON_LEFT_SHOULDER, "cyc": JOY_BUTTON_RIGHT_SHOULDER, "menu": JOY_BUTTON_START, "hint": JOY_BUTTON_BACK}
var stick := Vector2.ZERO      ## Touch-Joystick
var touch := false
var bot_dir := Vector2.ZERO    ## für automatische Tests

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a: String in KEYS:
		InputMap.add_action(a, 0.4)
		for k: int in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(a, e)
		if PAD.has(a):
			var b := InputEventJoypadButton.new()
			b.button_index = PAD[a]
			InputMap.action_add_event(a, b)
	for s: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = s[1]
		m.axis_value = s[2]
		InputMap.action_add_event(s[0], m)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and not touch:
		touch = true
	if e.is_action_pressed("full") and not e.is_echo():
		toggle_full()

func toggle_full() -> void:
	var f := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if f else DisplayServer.WINDOW_MODE_FULLSCREEN)

func dir() -> Vector2:
	if bot_dir != Vector2.ZERO:
		return bot_dir
	if stick.length() > 0.25:
		return stick.limit_length(1.0)
	return Input.get_vector("left", "right", "up", "down").limit_length(1.0)

func just(a: String) -> bool:
	return Input.is_action_just_pressed(a)

func held(a: String) -> bool:
	return Input.is_action_pressed(a)

func confirm() -> bool:
	return just("act") or just("atk") or just("tapa")

func tap(a: String) -> void:
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(a)
