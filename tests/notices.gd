extends SceneTree
func _init():
	var out := FileAccess.open("res://dist/Godot-LICENSES.txt",FileAccess.WRITE)
	out.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		out.store_line("\n"+component.name)
		for part in component.parts:
			out.store_line(part.license)
			out.store_line("\n".join(part.copyright))
	var licenses := Engine.get_license_info()
	for key in licenses:
		out.store_line("\n"+key+"\n"+licenses[key])
	out.close()
	quit()
