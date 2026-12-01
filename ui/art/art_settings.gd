class_name ArtSettings
extends RefCounted
## Theme and numbers choice in user://settings.json (kit design 16.5); never in the progress file.

const PATH := "user://settings.json"


## Defaults when the file is missing or damaged.
static func read(path := PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return sanitize(null)
	return sanitize(JSON.parse_string(FileAccess.get_file_as_string(path)))


static func write(data: Dictionary, path := PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(sanitize(data)))
	f.close()
	return true


## Known keys checked per key (wrong type or unknown theme: default); unknown keys kept.
static func sanitize(data: Variant) -> Dictionary:
	var out := {"theme": Art.ids()[0], "numbers": false}
	if typeof(data) != TYPE_DICTIONARY:
		return out
	for k in data:
		if not out.has(k):
			out[k] = data[k]
	var t: Variant = data.get("theme")
	if t is String and Art.THEMES.has(t):
		out.theme = t
	var n: Variant = data.get("numbers")
	if n is bool:
		out.numbers = n
	return out
