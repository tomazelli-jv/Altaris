extends RefCounted
## Validation of the declarative fields consumed by the current prototype.
const ATTRS = ["FOR","AGI","CON","DES","INT","PER","CAR","VON"]
const SKILLS = ["strike","heavy","fire","aim","heal","guard","move","potion","stabilize","flee"]
const Proficiencies = preload("res://scripts/proficiency_system.gd")
var proficiency_data = Proficiencies.new().data
var error_message := ""

func fail(message: String) -> bool:
	error_message = message
	return false

func number(v) -> bool:
	return (v is int or v is float) and is_finite(float(v))

func validate(c: Dictionary) -> bool:
	error_message = ""
	for key in ["classes","items","locations","events","encounters","enemies"]:
		if not c.get(key) is Dictionary or c[key].is_empty(): return fail("Tabela inválida: " + key)
	for key in ["id","title","start","opening"]:
		if not c.get(key) is String or c[key].is_empty(): return fail("Campo inválido: " + key)
	if not c.locations.has(c.start) or not c.events.has(c.opening): return fail("Início ou evento inicial inexistente.")
	for table in ["classes","items","locations","events","encounters","enemies"]:
		for id in c[table]:
			if not id is String or id.strip_edges() != id or id.is_empty() or not c[table][id] is Dictionary: return fail("Identificador ou registro inválido em " + table)
	for id in c.items:
		var i = c.items[id]
		if not i.get("name") is String or not i.get("description") is String or not i.get("type") is String or not number(i.get("weight")) or float(i.weight)<0 or not number(i.get("price")) or float(i.price)<0: return fail("Item inválido: " + id)
		if i.type == "weapon" and (not number(i.get("damage")) or not number(i.get("requirement")) or not i.get("attribute", "") in ATTRS or not i.get("range", "") in ["melee","ranged"]): return fail("Arma inválida: " + id)
	for id in c.classes:
		var cls = c.classes[id]
		if not cls.get("description") is String or not cls.get("weapon") is String or not c.items.has(cls.weapon) or c.items[cls.weapon].type != "weapon" or not cls.get("skills") is Array: return fail("Classe inválida: " + id)
		for skill in cls.skills:
			if not skill is String or not skill in SKILLS: return fail("Habilidade inválida: " + id)
	for id in c.locations:
		var loc = c.locations[id]
		if not loc.get("name") is String or not loc.get("description") is String or not loc.get("routes") is Dictionary or not loc.get("events") is Array: return fail("Localidade inválida: " + id)
		for target in loc.routes:
			if not c.locations.has(target) or not number(loc.routes[target]) or float(loc.routes[target])<=0: return fail("Rota inválida: " + id)
		for event in loc.events:
			if not event is String or not c.events.has(event): return fail("Evento de localidade inválido: " + id)
	for id in c.enemies:
		var enemy = c.enemies[id]
		if not enemy.get("name") is String or not number(enemy.get("hp")) or float(enemy.hp)<=0 or not number(enemy.get("attack")) or not number(enemy.get("agi")) or not enemy.get("row", "") in ["front","back"]: return fail("Inimigo inválido: " + id)
	for id in c.encounters:
		var encounter = c.encounters[id]
		if not encounter.get("name") is String or not encounter.get("enemies") is Array or encounter.enemies.is_empty() or not encounter.get("reward") is Dictionary: return fail("Encontro inválido: " + id)
		for enemy in encounter.enemies:
			if not enemy is String or not c.enemies.has(enemy): return fail("Inimigo inexistente: " + id)
		for key in ["win","lose"]:
			if encounter.has(key) and (not encounter[key] is String or (encounter[key] != "" and not c.events.has(encounter[key]))): return fail("Destino inválido: " + id)
		if encounter.reward.has("item") and (not encounter.reward.item is String or not c.items.has(encounter.reward.item)): return fail("Recompensa inválida: " + id)
		for key in ["gold","xp"]:
			if encounter.reward.has(key) and (not number(encounter.reward[key]) or float(encounter.reward[key])<0): return fail("Recompensa inválida: " + id)
	for id in c.events:
		var event = c.events[id]
		if not event.get("title") is String or not event.get("text") is String or not event.get("choices") is Array or event.choices.is_empty(): return fail("Evento inválido: " + id)
		if not effects_valid(event.get("on_enter", []), c): return false
		for choice in event.choices:
			if not choice is Dictionary or not choice.get("label") is String: return fail("Escolha inválida: " + id)
			for key in ["next","success","failure"]:
				if choice.has(key) and (not choice[key] is String or (choice[key] != "" and not c.events.has(choice[key]))): return fail("Evento de destino inválido: " + id)
			for key in ["encounter","failure_encounter"]:
				if choice.has(key) and (not choice[key] is String or not c.encounters.has(choice[key])): return fail("Encontro inexistente: " + id)
			for key in ["test","requires"]:
				if choice.has(key):
					if not choice[key] is Dictionary: return fail("Condição inválida: " + id)
					var req = choice[key]
					if req.has("attribute") and (not req.attribute is String or not req.attribute in ATTRS): return fail("Atributo inválido: " + id)
					for numeric in ["dc","min","gold","level"]:
						if req.has(numeric) and not number(req[numeric]): return fail("Valor de condição inválido: " + id)
					if key == "test" and (not req.has("attribute") or not req.has("dc")): return fail("Teste incompleto: " + id)
					if req.has("not_skill") and (not req.not_skill is String or not req.not_skill in SKILLS): return fail("Habilidade inválida: " + id)
			if not effects_valid(choice.get("effects", []), c): return false
	return true

func effects_valid(effects, c: Dictionary) -> bool:
	if not effects is Array: return fail("Lista de efeitos inválida.")
	for e in effects:
		if not e is Dictionary: return fail("Efeito inválido.")
		for key in ["gold","xp","reputation","delta","qty","hours"]:
			if e.has(key) and not number(e[key]): return fail("Valor inválido em efeito: " + key)
		for key in ["flag","relation","item","schedule","skill","discover_skill","mentor","grant_trait","remove_trait","acquire_proficiency"]:
			if e.has(key) and (not e[key] is String or e[key].is_empty()): return fail("Identificador inválido em efeito: " + key)
		if e.has("item") and not c.items.has(e.item): return fail("Item de efeito inexistente.")
		if e.has("schedule") and not c.events.has(e.schedule): return fail("Evento agendado inexistente.")
		if e.has("skill") and not e.skill in SKILLS: return fail("Habilidade de efeito inexistente.")
		if e.has("discover_skill") and (not proficiency_data.skills.has(e.discover_skill) or e.get("mentor", "") != proficiency_data.skills[e.discover_skill].get("mentor", "")): return fail("Descoberta inválida.")
		if e.has("acquire_proficiency") and not proficiency_data.proficiencies.has(e.acquire_proficiency): return fail("Proficiência inválida.")
		if e.has("proficiency_xp"):
			var reward = e.proficiency_xp
			if not reward is Dictionary or not reward.get("id") is String or not proficiency_data.proficiencies.has(reward.id) or not number(reward.get("amount")) or float(reward.amount) <= 0 or float(reward.amount) != float(int(reward.amount)): return fail("Experiência de proficiência inválida.")
		for key in ["grant_trait", "remove_trait"]:
			if e.has(key) and not proficiency_data.traits.has(e[key]): return fail("Característica de efeito inexistente.")
	return true
