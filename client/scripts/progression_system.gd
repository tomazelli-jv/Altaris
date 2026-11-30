extends RefCounted

func initialize(hero: Dictionary) -> void:
	if not hero.has("progression_version"): hero.progression_version = 1
	if not hero.has("proficiencies"): hero.proficiencies = {}
	if not hero.has("known_skills"): hero.known_skills = []
	if not hero.has("mentors"): hero.mentors = []
	if not hero.has("acquired_traits"): hero.acquired_traits = []
	if not hero.has("history"): hero.history = []
	if not hero.has("proficiency_training_day"): hero.proficiency_training_day = -1

func record(state: Dictionary, category: String, description: String, source: String = "") -> void:
	var hero: Dictionary = state.hero
	hero.history.append({"id":Crypto.new().generate_random_bytes(16).hex_encode(), "category":category, "description":description, "clock":float(state.clock), "source":source})

func valid(hero: Dictionary) -> bool:
	if not hero.has("progression_version"): return true
	if not (hero.progression_version is int or hero.progression_version is float) or float(hero.progression_version) != 1.0 or not hero.get("known_skills") is Array or not hero.get("mentors") is Array or not hero.get("acquired_traits") is Array or not hero.get("history") is Array: return false
	if not (hero.get("proficiency_training_day") is float or hero.get("proficiency_training_day") is int) or not is_finite(float(hero.proficiency_training_day)) or float(hero.proficiency_training_day) != float(int(hero.proficiency_training_day)) or int(hero.proficiency_training_day) < -1: return false
	for id in hero.known_skills + hero.mentors:
		if not id is String: return false
	for entry in hero.history:
		if not entry is Dictionary or not entry.get("id") is String or not entry.get("category") is String or not entry.get("description") is String or not entry.get("source") is String or not (entry.get("clock") is int or entry.get("clock") is float) or not is_finite(float(entry.clock)): return false
	var seen = {}
	for entry in hero.acquired_traits:
		if not entry is Dictionary or not entry.get("id") is String or seen.has(entry.id) or not entry.get("source") is String or not entry.get("description") is String or not entry.get("effect") is Dictionary or entry.get("duration") != "permanent" or not (entry.get("clock") is int or entry.get("clock") is float) or not is_finite(float(entry.clock)): return false
		seen[entry.id] = true
	return true
