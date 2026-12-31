extends SceneTree
## Halbiert die großen Oberflächen für den Browser (tools/web.sh, in einer Kopie
## des Projekts). Dort zeigt das Spiel sie ohnehin nur mit 512 Punkten.


func _init() -> void:
	for dir: String in ["res://assets/photos", "res://assets/surfaces"]:
		for file in DirAccess.get_files_at(dir):
			var path := dir.path_join(file)
			if not file.ends_with(".webp") or not FileAccess.get_file_as_string(path + ".import").contains('importer="image"'):
				continue
			var im := Image.load_from_file(ProjectSettings.globalize_path(path))
			if im.get_width() > 512:
				im.resize(512, 512, Image.INTERPOLATE_LANCZOS)
				im.save_webp(path, true, 0.95 if file.ends_with("_n.webp") else 0.9)
	quit()
