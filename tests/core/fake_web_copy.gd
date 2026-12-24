extends WebCopy
## The browser's localStorage, stood in for headless runs.

var items := {}
var full := false
var blocked := false
## How far the computer's clock has been set since the files were written (s).
var clock_moved := 0


func _now() -> int:
	return super() + clock_moved


func _get_item(key: String) -> String:
	return "" if blocked else items.get(key, "")


func _set_item(key: String, value: String) -> bool:
	if blocked or full:
		return false
	items[key] = value
	return true


func _remove_item(key: String) -> void:
	if not blocked:
		items.erase(key)
