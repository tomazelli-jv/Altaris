extends RefCounted

func evaluate(state: Dictionary, definition: Dictionary) -> Array:
	var h: Dictionary = state.hero
	var result = []
	if definition.has("attribute"):
		var label = "Inteligência" if definition.attribute == "INT" else str(definition.attribute)
		result.append({"label":"%s %d" % [label, int(definition.get("minimum",0))], "ok":int(h.attrs.get(definition.attribute,0)) >= int(definition.get("minimum",0))})
	if definition.has("level"): result.append({"label":"Nível %d" % int(definition.level), "ok":int(h.level) >= int(definition.level)})
	if definition.has("proficiency"):
		var prof = h.get("proficiencies", {}).get(definition.proficiency, {})
		var label = "Magia elemental" if definition.proficiency == "elemental" else str(definition.proficiency)
		result.append({"label":"%s: %d XP" % [label, int(definition.get("proficiency_xp",0))], "ok":not prof.is_empty() and int(prof.xp) >= int(definition.get("proficiency_xp",0))})
	if definition.has("mentor"): result.append({"label":"Mestra arcana conhecida" if definition.mentor == "arcana" else "Mentor: " + str(definition.mentor), "ok":h.get("mentors", []).has(definition.mentor)})
	if definition.has("location"): result.append({"label":"Em Eldoria" if definition.location == "eldoria" else "Local: " + str(definition.location), "ok":state.location == definition.location})
	if definition.has("gold"): result.append({"label":"%d moedas" % int(definition.gold), "ok":int(state.gold) >= int(definition.gold)})
	for proficiency in definition.get("required_proficiencies", {}):
		var prof = h.get("proficiencies", {}).get(proficiency, {})
		result.append({"label":"%s: %d XP" % [proficiency,int(definition.required_proficiencies[proficiency])], "ok":not prof.is_empty() and int(prof.xp)>=int(definition.required_proficiencies[proficiency])})
	for attr in definition.get("attributes", {}):
		result.append({"label":"%s %d" % [attr, int(definition.attributes[attr])], "ok":int(h.attrs.get(attr,0)) >= int(definition.attributes[attr])})
	for skill in definition.get("required_skills", []):
		result.append({"label":"Habilidade: " + str(skill), "ok":h.skills.has(skill)})
	for knowledge in definition.get("required_knowledge", []):
		result.append({"label":"Conhecimento: " + str(knowledge), "ok":h.get("known_skills", []).has(knowledge)})
	for flag in definition.get("required_flags", []):
		result.append({"label":"Acontecimento: " + str(flag), "ok":bool(state.flags.get(flag, false))})
	for item in definition.get("items", {}):
		var item_data: Dictionary = state.campaign.items.get(item, {})
		var bag: Dictionary = state.supplies if item_data.get("type", "") in ["supply", "material"] else state.inventory
		var qty = int(bag.get(item,0)) if not item_data.is_empty() else 0
		result.append({"label":"%s × %d" % [item, int(definition.items[item])], "ok":qty >= int(definition.items[item])})
	return result
