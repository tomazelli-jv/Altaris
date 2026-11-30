extends SceneTree
const Validator = preload("res://scripts/content_validator.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: print("OK: " + message)
	else:
		failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
	var v = Validator.new()
	check(data is Dictionary and v.validate(data), "campanha padrão: " + v.error_message)
	if data is Dictionary:
		var bad = data.duplicate(true)
		bad.classes.Guerreiro.weapon = "inexistente"
		check(not v.validate(bad), "arma inexistente")
		bad = data.duplicate(true)
		bad.locations.eldoria.routes.forest = -1
		check(not v.validate(bad), "rota inválida")
		bad = data.duplicate(true)
		bad.events.arrival.choices[0].effects = [{"item":"inexistente"}]
		check(not v.validate(bad), "efeito inválido")
		bad = data.duplicate(true)
		bad.encounters.bandits.enemies = ["inexistente"]
		check(not v.validate(bad), "inimigo inexistente")
	print("%d verificações; %d falhas." % [checks, failures])
	quit(1 if failures else 0)
