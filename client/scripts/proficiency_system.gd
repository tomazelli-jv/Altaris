extends RefCounted

var data: Dictionary

func _init() -> void:
	var file = FileAccess.open("res://data/progression.json", FileAccess.READ)
	if file: data = JSON.parse_string(file.get_as_text())

func rank(xp: int) -> Dictionary:
	var found: Dictionary = data.ranks[0]
	for entry in data.ranks:
		if xp >= int(entry.xp): found = entry
	return found

func modifier(hero: Dictionary, id: String) -> int:
	var entry = hero.get("proficiencies", {}).get(id, {})
	return int(rank(int(entry.xp)).modifier) if not entry.is_empty() else 0

func acquire(hero: Dictionary, id: String, xp: int = 0) -> bool:
	if not data.proficiencies.has(id) or hero.proficiencies.has(id) or xp < 0: return false
	hero.proficiencies[id] = {"xp":mini(xp, int(data.ranks[-1].xp)), "daily_day":-1, "daily_xp":0}
	return true

func grant(hero: Dictionary, id: String, amount: int, day: int) -> int:
	if amount <= 0 or not hero.get("proficiencies", {}).has(id): return 0
	var entry: Dictionary = hero.proficiencies[id]
	if int(entry.daily_day) != day:
		entry.daily_day = day
		entry.daily_xp = 0
	var earned = mini(amount, mini(int(data.daily_xp_limit)-int(entry.daily_xp), int(data.ranks[-1].xp)-int(entry.xp)))
	if earned <= 0: return 0
	entry.xp += earned
	entry.daily_xp += earned
	return earned

func valid(hero: Dictionary) -> bool:
	if not hero.get("proficiencies") is Dictionary: return false
	for id in hero.proficiencies:
		if not data.proficiencies.has(id) or not hero.proficiencies[id] is Dictionary: return false
		var p: Dictionary = hero.proficiencies[id]
		for field in ["xp", "daily_day", "daily_xp"]:
			if not (p.get(field) is int or p.get(field) is float) or not is_finite(float(p[field])) or float(p[field]) != float(int(p[field])): return false
		if int(p.xp)<0 or int(p.xp)>int(data.ranks[-1].xp) or int(p.daily_day)<-1 or int(p.daily_xp)<0 or int(p.daily_xp)>int(data.daily_xp_limit): return false
	return true
