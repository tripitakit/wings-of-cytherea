class_name SaveGame
extends RefCounted
## Salvataggio della partita su disco (JSON): crediti, potenziamenti, contratti e habitat di
## ripartenza. Scrittura sicura (file temporaneo poi rinomina); un file assente o rotto vale
## come partita nuova.

const DEFAULT_PATH: String = "user://savegame.json"
const VERSION: int = 1


## Scrive i dati in path. Prima su path.tmp, poi rinomina: un crash a meta' non rompe il salvataggio.
static func write(path: String, data: Dictionary) -> Error:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return DirAccess.get_open_error()
	return dir.rename(tmp.get_file(), path.get_file())


## Dati salvati, oppure {} se il file manca o non e' un oggetto JSON valido.
static func read(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


static func erase(path: String) -> void:
	for p: String in [path, path + ".tmp"]:
		if not p.is_empty() and FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
