extends RefCounted
## JSON storage. A previous file is moved aside before replacing it.
var error_message := ""
var backup_limit := 3

func backups(path: String) -> Array:
	var full = ProjectSettings.globalize_path(path)
	var dir = DirAccess.open(full.get_base_dir())
	var result: Array = []
	if dir == null: return result
	for name in dir.get_files():
		if name.begins_with(full.get_file() + ".bak."):
			result.append(full.get_base_dir().path_join(name))
	result.sort_custom(func(a, b): return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return result

func read_validated(path: String, validator: Callable) -> Dictionary:
	var data = read(path)
	if not data.is_empty() and validator.call(data): return data
	for backup in backups(path):
		data = read(backup)
		if not data.is_empty() and validator.call(data):
			error_message = "Arquivo principal indisponível ou inválido; dados recuperados de cópia de segurança."
			return data
	error_message = "Arquivo e cópias de segurança ausentes ou inválidos."
	return {}

func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		error_message = "Arquivo não encontrado."
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		error_message = "Não foi possível abrir o arquivo."
		return {}
	var json = JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		error_message = "Arquivo inválido ou corrompido."
		return {}
	error_message = ""
	return json.data

func write(path: String, value: Dictionary) -> bool:
	error_message = ""
	var absolute = ProjectSettings.globalize_path(path)
	var temp = absolute + ".tmp." + Crypto.new().generate_random_bytes(8).hex_encode()
	var file = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		error_message = "Não foi possível criar o arquivo temporário."
		return false
	file.store_string(JSON.stringify(value, "\t"))
	file.flush()
	var err = file.get_error()
	file.close()
	if err != OK:
		error_message = "Não foi possível gravar os dados."
		return false
	var backup = ""
	if FileAccess.file_exists(absolute):
		backup = absolute + ".bak." + Crypto.new().generate_random_bytes(8).hex_encode()
		if DirAccess.rename_absolute(absolute, backup) != OK:
			error_message = "Não foi possível preservar o arquivo anterior."
			return false
	if DirAccess.rename_absolute(temp, absolute) != OK:
		if backup != "":
			DirAccess.rename_absolute(backup, absolute)
		error_message = "Não foi possível concluir a gravação; verifique o arquivo anterior ou sua cópia de segurança."
		return false
	var old_backups = backups(path)
	for i in range(maxi(backup_limit, 1), old_backups.size()):
		DirAccess.remove_absolute(old_backups[i])
	return true
