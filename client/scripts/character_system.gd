extends RefCounted
const ATTRS = ["FOR","AGI","CON","DES","INT","PER","CAR","VON"]
const OPTIONS_PATH = "res://data/character_options.json"
var options: Dictionary = {}

func _init() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(OPTIONS_PATH))
	if parsed is Dictionary: options = parsed

func defaults(data: Dictionary) -> Dictionary:
	var result = data.duplicate(true)
	for key in ["gender","portrait","build","eye_color","hair_color","physical_features","appearance_description","origin","personality","motivations","goals","fears","notes"]:
		if not result.has(key): result[key] = ""
	if not result.has("age"): result.age = 18
	if not result.has("height_cm"): result.height_cm = 170
	if not result.has("traits"): result.traits = []
	return result

func portrait_options(race: String, gender: String) -> Array:
	var race_data=options.get("races",{}).get(race,{})
	var catalog=race_data.get("portraits",{})
	if not catalog is Dictionary: return []
	var entries=catalog.get(gender,[])
	return entries if entries is Array else []

func portrait_path(race: String, gender: String, portrait_id: String = "") -> String:
	for entry in portrait_options(race,gender):
		if entry is Dictionary and (portrait_id == "" or entry.get("id","") == portrait_id):
			return str(entry.get("image",""))
	return ""

func update_appearance(draft: Dictionary, race: String, gender: String) -> void:
	draft.race=race
	draft.gender=gender
	draft.appearance_version=1
	var selected=str(draft.get("portrait",""))
	if selected != "" and portrait_path(race,gender,selected) == "": draft.portrait=""

func trait_cost(traits: Array) -> int:
	var total = 0
	for id in traits:
		if options.traits.has(id): total += int(options.traits[id].cost)
	return total

func trait_hp(traits: Array) -> int:
	var total = 0
	for id in traits:
		if options.traits.has(id): total += int(options.traits[id].effects.get("max_hp",0))
	return total

func derived(attrs: Dictionary, traits: Array = []) -> Dictionary:
	return {"hp":50+5*int(attrs.CON)+trait_hp(traits), "mana":4*int(attrs.INT)+2*int(attrs.VON), "energy":30+3*int(attrs.CON)+2*int(attrs.FOR)}

func valid_traits(traits: Array) -> bool:
	var seen = {}
	var negatives = 0
	for id in traits:
		if not id is String or seen.has(id) or not options.traits.has(id): return false
		seen[id] = true
		if int(options.traits[id].cost)<0: negatives += 1
	for id in traits:
		for other in options.traits[id].incompatible:
			if seen.has(other): return false
	return negatives <= int(options.creation_rules.max_disadvantages) and trait_cost(traits) <= int(options.creation_rules.trait_points)

func valid(identity: Dictionary, campaign: Dictionary) -> bool:
	if identity.has("id"):
		if not identity.id is String or identity.id.length()!=32: return false
		for c in identity.id:
			if not "0123456789abcdef".contains(c): return false
	if not identity.get("name", "") is String or identity.name.strip_edges().is_empty(): return false
	if not identity.get("attrs") is Dictionary or not campaign.get("classes") is Dictionary or not campaign.classes.has(identity.get("class_name", "")): return false
	if not identity.get("race") is String or not options.get("races", {}).has(identity.race): return false
	if not identity.get("background") is String: return false
	if campaign.has("allowed_races") and (not campaign.allowed_races is Array or not identity.race in campaign.allowed_races): return false
	if campaign.has("allowed_classes") and (not campaign.allowed_classes is Array or not identity["class_name"] in campaign.allowed_classes): return false
	if identity.attrs.size() != ATTRS.size(): return false
	var total = 0
	for key in ATTRS:
		var value = identity.attrs.get(key)
		if not (value is int or value is float) or float(value) != float(int(value)) or int(value)<5 or int(value)>15: return false
		total += int(value)
	if total != 64: return false
	for key in ["gender","portrait","build","eye_color","hair_color","physical_features","appearance_description","origin","personality","motivations","goals","fears","notes"]:
		if identity.has(key) and not identity[key] is String: return false
	if identity.has("appearance_version"):
		if not (identity.appearance_version is int or identity.appearance_version is float) or identity.appearance_version != 1: return false
		if not identity.get("gender","") in ["Masculino","Feminino"]: return false
		var portrait=str(identity.get("portrait",""))
		if portrait != "" and portrait_path(identity.race,identity.gender,portrait).is_empty(): return false
	for key in ["age","height_cm"]:
		if identity.has(key) and (not (identity[key] is int or identity[key] is float) or float(identity[key]) != float(int(identity[key])) or int(identity[key]) < 1 or int(identity[key]) > 300): return false
	if identity.has("traits") and (not identity.traits is Array or not valid_traits(identity.traits)): return false
	if campaign.has("allowed_traits"):
		if not campaign.allowed_traits is Array: return false
		for id in identity.get("traits", []):
			if not campaign.allowed_traits.has(id): return false
	return true
