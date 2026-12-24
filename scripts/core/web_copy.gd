class_name WebCopy
extends RefCounted
## A second copy of a saved file, in the browser's localStorage. On the web a saved file reaches
## IndexedDB some time later, so a page closed at once would lose it; localStorage is written before
## the call returns. Outside a browser this does nothing.

const PREFIX := "busycat:"
## localStorage throws when site data is blocked or full; nothing of that may reach the page. Texts
## go to these functions as arguments, so no character in them is ever read as code.
const SHIM := """window.__busycatCopy = {
	read(key) { try { return localStorage.getItem(key); } catch (e) { return null; } },
	write(key, value) { try { localStorage.setItem(key, value); return true; } catch (e) { return false; } },
	drop(key) { try { localStorage.removeItem(key); } catch (e) {} },
};"""

var _shim: Variant


## Call at every save of `path`, with the text the file gets.
func keep(path: String, text: String) -> void:
	# Never earlier than the file this save replaces: a clock set back must not make the file of
	# before look newer than this copy.
	var at := _now()
	if FileAccess.file_exists(path):
		at = maxi(at, FileAccess.get_modified_time(path))
	if not _set_item(PREFIX + path, JSON.stringify({"at": at, "text": text})):
		_remove_item(PREFIX + path) # or an older copy could win over this save


## The text kept for `path`, or "" if there is none, it is damaged, or the file (or one of `also`)
## was written after it, say by a version of the game that keeps no copy. The caller checks that
## the text is what it expects.
func newer(path: String, also: Array[String] = []) -> String:
	var parser := JSON.new()
	if parser.parse(_get_item(PREFIX + path)) != OK or not parser.data is Dictionary:
		return ""
	var at: Variant = parser.data.get("at")
	var text: Variant = parser.data.get("text")
	if not at is float or not text is String:
		return ""
	for file_path in [path] + also:
		if FileAccess.file_exists(file_path) and FileAccess.get_modified_time(file_path) > int(at):
			return ""
	return text


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _get_item(key: String) -> String:
	var found: Variant = _browser().read(key) if _browser() != null else null
	return found if found is String else ""


func _set_item(key: String, value: String) -> bool:
	return _browser() != null and _browser().write(key, value) == true


func _remove_item(key: String) -> void:
	if _browser() != null:
		_browser().drop(key)


func _browser() -> Variant:
	if _shim == null and OS.has_feature("web"):
		JavaScriptBridge.eval(SHIM, true)
		_shim = JavaScriptBridge.get_interface("__busycatCopy")
	return _shim
