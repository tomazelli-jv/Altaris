extends RefCounted

func evaluate(state: Dictionary, definition: Dictionary) -> Array:
	var h: Dictionary = state.hero
	var prof = h.get("proficiencies", {}).get(definition.proficiency, {})
	return [
		{"label":"Inteligência %d" % int(definition.minimum), "ok":int(h.attrs.get(definition.attribute,0)) >= int(definition.minimum)},
		{"label":"Nível %d" % int(definition.level), "ok":int(h.level) >= int(definition.level)},
		{"label":"Magia elemental: %d XP" % int(definition.proficiency_xp), "ok":not prof.is_empty() and int(prof.xp) >= int(definition.proficiency_xp)},
		{"label":"Mestra arcana conhecida", "ok":h.get("mentors", []).has(definition.mentor)},
		{"label":"Em Eldoria", "ok":state.location == definition.location},
		{"label":"%d moedas" % int(definition.gold), "ok":int(state.gold) >= int(definition.gold)}
	]
