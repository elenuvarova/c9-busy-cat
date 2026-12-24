extends WebCopy
## The browser's localStorage, stood in for headless runs.

var items := {}
var full := false
var blocked := false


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
