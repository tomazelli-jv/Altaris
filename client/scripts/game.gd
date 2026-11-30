extends RefCounted
const Persistence = preload("res://scripts/persistence.gd")
const RulesSystem = preload("res://scripts/rules_system.gd")
const ContentValidator = preload("res://scripts/content_validator.gd")
const Characters = preload("res://scripts/character_system.gd")
const Proficiencies = preload("res://scripts/proficiency_system.gd")
const Progression = preload("res://scripts/progression_system.gd")
const Learning = preload("res://scripts/learning_system.gd")
## Local rules engine. Presentation never rolls or mutates combat directly.
const ATTRS = ["FOR","AGI","CON","DES","INT","PER","CAR","VON"]
const SAVE = "user://altaris_save.json"
const LIBRARY = "user://altaris_library.json"
const CUSTOM = "user://altaris_campaign.json"
const SKILLS = {
	"strike":{"name":"Ataque básico","ap":2,"energy":3,"mana":0},
	"heavy":{"name":"Ataque pesado","ap":3,"energy":12,"mana":0},
	"fire":{"name":"Chama arcana","ap":3,"energy":0,"mana":15},
	"aim":{"name":"Disparo preciso","ap":3,"energy":8,"mana":0},
	"heal":{"name":"Cura vital","ap":2,"energy":0,"mana":12},
	"guard":{"name":"Defender","ap":2,"energy":0,"mana":0},
	"move":{"name":"Mudar fileira","ap":1,"energy":0,"mana":0},
	"potion":{"name":"Usar poção","ap":1,"energy":0,"mana":0},
	"stabilize":{"name":"Estabilizar aliado","ap":2,"energy":0,"mana":0},
	"flee":{"name":"Tentar fugir","ap":3,"energy":5,"mana":0}
}
var content: Dictionary = {}
var state: Dictionary = {}
var rng = RandomNumberGenerator.new()
var persistence_enabled = true
var storage = Persistence.new()
var storage_root = "user://"
var active_slot = ""
var last_error = ""
var characters = Characters.new()
var proficiencies = Proficiencies.new()
var progression = Progression.new()
var learning = Learning.new()

func _init():
	rng.randomize()
	content = read_json("res://data/campaign.json")

func read_json(path: String) -> Dictionary:
	return storage.read(path)

func write_json(path: String, value: Dictionary) -> bool:
	var ok = storage.write(path, value)
	last_error = storage.error_message
	return ok

func library() -> Array:
	var path = storage_root.path_join("altaris_library.json")
	if not FileAccess.file_exists(path) and storage.backups(path).is_empty():
		last_error = ""
		return []
	var data = storage.read_validated(path, valid_library)
	last_error = storage.error_message
	return data.get("characters", [])

func valid_library(data: Dictionary) -> bool:
	if not data.get("characters") is Array: return false
	var ids = {}
	for entry in data.characters:
		if not entry is Dictionary: return false
		if entry.has("id"):
			if not entry.id is String or not valid_slot_id(entry.id) or ids.has(entry.id): return false
			ids[entry.id] = true
		if not valid_identity(entry, content):
			# Previous versions allowed arbitrary race labels in otherwise valid identities.
			var compatible = entry.duplicate(true)
			if not entry.get("race") is String: return false
			compatible.race = "Humano"
			if not valid_identity(compatible, content): return false
	return true

func add_identity(identity: Dictionary) -> bool:
	if not valid_identity(identity, content):
		last_error = "Personagem inválido."
		return false
	var path = storage_root.path_join("altaris_library.json")
	var entries = library()
	if last_error != "" and not last_error.begins_with("Arquivo principal indisponível"):
		return false
	if identity.has("id"):
		if not valid_slot_id(identity.id): last_error="Identificador inválido."; return false
		for entry in entries:
			if entry.get("id", "") == identity.id: last_error="Identificador duplicado."; return false
	entries.append(identity.duplicate(true))
	return write_json(path, {"characters":entries})

func library_entries() -> Array:
	var entries = library()
	var result = []
	for i in range(entries.size()):
		var entry = characters.defaults(entries[i])
		if not entry.has("id"): entry.id = (JSON.stringify(entries[i]) + ":" + str(i)).sha256_text().substr(0,32)
		result.append(entry)
	return result

func update_identity(id: String, identity: Dictionary) -> bool:
	var entries = library_entries()
	if last_error != "" and not last_error.begins_with("Arquivo principal indisponível"): return false
	if not valid_slot_id(id) or identity.get("id", "") != id or not valid_identity(identity, content): last_error="Personagem inválido."; return false
	for i in range(entries.size()):
		if entries[i].id == id:
			entries[i] = identity.duplicate(true)
			return write_json(storage_root.path_join("altaris_library.json"), {"characters":entries})
	last_error="Personagem não encontrado."
	return false

func duplicate_identity(id: String) -> bool:
	var entries = library_entries()
	if last_error != "" and not last_error.begins_with("Arquivo principal indisponível"): return false
	for entry in entries:
		if entry.id == id:
			var copy = entry.duplicate(true)
			copy.id = Crypto.new().generate_random_bytes(16).hex_encode()
			copy.name += " (cópia)"
			entries.append(copy)
			return write_json(storage_root.path_join("altaris_library.json"), {"characters":entries})
	last_error="Personagem não encontrado."
	return false

func delete_identity(id: String) -> bool:
	var entries = library_entries()
	if last_error != "" and not last_error.begins_with("Arquivo principal indisponível"): return false
	for i in range(entries.size()):
		if entries[i].id == id:
			entries.remove_at(i)
			return write_json(storage_root.path_join("altaris_library.json"), {"characters":entries})
	last_error="Personagem não encontrado."
	return false

func valid_identity(identity: Dictionary, campaign: Dictionary) -> bool:
	return characters.valid(identity, campaign)

func modifier(value: int) -> int:
	return RulesSystem.modifier(value)

func roll(attr: String, dc: int) -> Dictionary:
	var value = int(state.hero.attrs.get(attr, 5))
	var die = rng.randi_range(1,20)
	var mod = modifier(value)
	return {"die":die,"mod":mod,"total":die+mod,"dc":dc,"success":die+mod>=dc}

func actor(id: String, label: String, hp: int, atk: int, agi: int, row: String, side: String) -> Dictionary:
	return {"id":id,"name":label,"hp":hp,"max_hp":hp,"attack":atk,"agi":agi,"row":row,"side":side,"status":"alive","guard":false,"ap":4,"successes":0,"failures":0,"mana":40,"energy":60}

func new_game(identity: Dictionary, campaign: Dictionary) -> bool:
	if not valid_identity(identity, campaign) or not valid_campaign(campaign):
		last_error = "Personagem ou campanha inválidos."
		return false
	active_slot = Crypto.new().generate_random_bytes(16).hex_encode()
	content = campaign.duplicate(true)
	var attrs: Dictionary = identity.attrs.duplicate(true)
	var cls: Dictionary = content.classes[identity["class_name"]]
	var derived = characters.derived(attrs,identity.get("traits", []))
	var hero = actor("hero",identity.name,derived.hp,12,int(attrs.AGI),"front","ally")
	hero.merge({"attrs":attrs,"class_name":identity["class_name"],"race":identity.race,"background":identity.background,"level":1,"xp":0,"points":0,"max_mana":4*int(attrs.INT)+2*int(attrs.VON),"max_energy":30+3*int(attrs.CON)+2*int(attrs.FOR),"skills":cls.skills.duplicate(),"weapon":cls.weapon,"talent":identity.get("talent","Nenhum"),"practice":0,"alchemy":0},true)
	hero.mana = hero.max_mana
	hero.energy = hero.max_energy
	hero["identity"] = characters.defaults(identity)
	hero["traits"] = identity.get("traits", []).duplicate()
	progression.initialize(hero)
	var class_prof = str(proficiencies.data.class_start.get(identity["class_name"], ""))
	var race_prof = str(proficiencies.data.race_start.get(identity.race, ""))
	if class_prof != "": proficiencies.acquire(hero, class_prof)
	if race_prof != "":
		if not proficiencies.acquire(hero, race_prof, int(proficiencies.data.race_xp)):
			hero.proficiencies[race_prof].xp += int(proficiencies.data.race_xp)
	var helena = actor("helena","Helena",65,9,8,"back","ally")
	var adrian = actor("adrian","Adrian",85,13,9,"front","ally")
	state = {"version":1,"campaign":content.duplicate(true),"hero":hero,"companions":[helena,adrian],"location":content.start,"clock":8.0,"gold":85,"inventory":{"potion":3},"supplies":{"ration":12,"water":12},"flags":{},"visited":{},"entered":{},"event":"","pending":[],"queue":[],"battle":{},"log":[],"reputation":0,"relations":{"helena":55,"adrian":55},"needs":{"food":100.0,"water":100.0,"rest":100.0,"morale":80.0},"stock":{"potion":10,"ration":30,"water":30,"herb":8,"steel":2},"training_day":-1,"world_stage":0}
	state["slot_created"] = Time.get_datetime_string_from_system(true)
	progression.record(state, "origem", "A jornada começou.", "campaign")
	state.inventory[cls.weapon]=1
	enter_event(content.opening)
	log_line("Campanha iniciada: " + content.title)
	return save_game()

func valid_campaign(c: Dictionary) -> bool:
	var validator = ContentValidator.new()
	var valid = validator.validate(c)
	if not valid: last_error = validator.error_message
	return valid

func valid_state(s: Dictionary) -> bool:
	if not s.get("version") is float and not s.get("version") is int: return false
	if int(s.version) != 1 or not s.get("campaign", null) is Dictionary or not valid_campaign(s.campaign): return false
	for key in ["hero", "inventory", "supplies", "flags", "visited", "relations", "needs", "stock", "battle"]:
		if not s.get(key, null) is Dictionary: return false
	for key in ["companions", "pending", "queue", "log"]:
		if not s.get(key, null) is Array: return false
	for key in ["location", "clock", "gold", "event", "training_day", "world_stage", "reputation"]:
		if not s.has(key): return false
	for key in ["name", "attrs", "skills", "weapon", "level", "xp", "points", "status", "hp", "max_hp", "mana", "energy"]:
		if not s.hero.has(key): return false
	if not s.location is String or not s.event is String or not s.campaign.locations.has(s.location) or (s.event != "" and not s.campaign.events.has(s.event)): return false
	for key in ["clock","gold","training_day","world_stage","reputation"]:
		if not (s[key] is int or s[key] is float) or not is_finite(float(s[key])): return false
	if not s.hero.attrs is Dictionary or not s.hero.skills is Array or not s.hero.weapon is String or not s.campaign.items.has(s.hero.weapon): return false
	for attr in ATTRS:
		if not (s.hero.attrs.get(attr) is int or s.hero.attrs.get(attr) is float): return false
	for skill in s.hero.skills:
		if not skill is String or not SKILLS.has(skill): return false
	if s.hero.has("progression_version") and (not progression.valid(s.hero) or not proficiencies.valid(s.hero)): return false
	if s.hero.has("progression_version"):
		var known = {}
		for id in s.hero.known_skills:
			if not proficiencies.data.skills.has(id) or known.has(id): return false
			known[id] = true
		var mentors = {}
		for id in s.hero.mentors:
			if mentors.has(id): return false
			mentors[id] = true
		for feature in s.hero.acquired_traits:
			var value = feature.effect.get("max_hp")
			if not proficiencies.data.traits.has(feature.id) or not (value is int or value is float) or not is_finite(float(value)) or absf(float(value))>1000.0: return false
	for a in [s.hero] + s.companions:
		if not a is Dictionary: return false
		for key in ["id","name","side","row","status"]:
			if not a.get(key) is String: return false
		for key in ["hp","max_hp","mana","energy","agi","attack","ap","successes","failures"]:
			if not (a.get(key) is int or a.get(key) is float) or not is_finite(float(a[key])): return false
		if not a.status in ["alive","down","stable","dead"] or not a.row in ["front","back"] or not a.get("guard") is bool: return false
	for bag in [s.inventory,s.supplies,s.stock]:
		for id in bag:
			if not id is String or not s.campaign.items.has(id) or not (bag[id] is int or bag[id] is float) or float(bag[id]) < 0 or float(bag[id]) != float(int(bag[id])): return false
	for key in ["food","water","rest","morale"]:
		if not (s.needs.get(key) is int or s.needs.get(key) is float): return false
	for pending in s.pending:
		if not pending is Dictionary or not pending.get("event") is String or not s.campaign.events.has(pending.event) or not (pending.get("at") is int or pending.get("at") is float): return false
	for event in s.queue:
		if not event is String or not s.campaign.events.has(event): return false
	return true

func slot_path(id: String) -> String:
	return storage_root.path_join("altaris_slot_" + id + ".json")

func valid_slot_id(id: String) -> bool:
	if id.length() != 32: return false
	for c in id:
		if not "0123456789abcdef".contains(c): return false
	return true

func list_slots() -> Array:
	var result: Array = []
	var dir = DirAccess.open(storage_root)
	if dir == null: return result
	var seen = {}
	for filename in dir.get_files():
		if filename.begins_with("altaris_slot_") and filename.contains(".json"):
			var id = filename.trim_prefix("altaris_slot_").get_slice(".json", 0)
			if not valid_slot_id(id): continue
			if seen.has(id) or FileAccess.file_exists(slot_path(id) + ".deleted"): continue
			seen[id] = true
			var data = storage.read_validated(slot_path(id), valid_slot_data)
			if not data.is_empty():
				var info = data.metadata.duplicate(true)
				info["id"] = id
				result.append(info)
	var legacy_path = storage_root.path_join("altaris_save.json")
	if (FileAccess.file_exists(legacy_path) or not storage.backups(legacy_path).is_empty()) and not storage.read_validated(legacy_path, valid_legacy_data).is_empty():
		result.append({"id":"legacy", "name":"Campanha anterior", "character":"", "updated":""})
	return result

func delete_slot(id: String) -> bool:
	if not valid_slot_id(id): return false
	var path = slot_path(id)
	if not storage.write(path + ".deleted", {"deleted":true}): return false
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK: return false
	return true

func valid_slot_data(data: Dictionary) -> bool:
	return data.get("format") == 2 and data.get("metadata") is Dictionary and data.get("state") is Dictionary and valid_state(data.state) and data.state.battle.is_empty()

func valid_legacy_data(data: Dictionary) -> bool:
	return valid_state(data) and data.battle.is_empty()

func save_game() -> bool:
	if state.is_empty(): return false
	if not persistence_enabled: return true
	if not state.battle.is_empty():
		last_error = "O salvamento durante combate ainda não é suportado."
		return false
	if not valid_slot_id(active_slot) or not valid_state(state):
		last_error = "Estado de campanha inválido."
		return false
	var metadata = {"name":state.campaign.title, "character":state.hero.name, "created":state.get("slot_created", ""), "updated":Time.get_datetime_string_from_system(true)}
	return write_json(slot_path(active_slot), {"format":2, "metadata":metadata, "state":state})

func load_game(id: String = "legacy") -> bool:
	if id != "legacy" and not valid_slot_id(id): return false
	var path = storage_root.path_join("altaris_save.json") if id == "legacy" else slot_path(id)
	if id != "legacy" and FileAccess.file_exists(path + ".deleted"):
		last_error = "Esta campanha foi excluída."
		return false
	var loaded = storage.read_validated(path, valid_legacy_data if id == "legacy" else valid_slot_data)
	last_error = storage.error_message
	if loaded.is_empty(): return false
	if id != "legacy":
		if int(loaded.get("format", 0)) != 2 or not loaded.get("state", null) is Dictionary:
			last_error = "Formato de campanha inválido ou corrompido."
			return false
		loaded = loaded.state
	if not valid_state(loaded) or not loaded.battle.is_empty():
		last_error = "Campanha inválida ou salva durante combate não suportado."
		return false
	state = loaded.duplicate(true)
	# Legacy campaigns receive empty progress, without granting new starting bonuses.
	progression.initialize(state.hero)
	content = state.campaign
	active_slot = Crypto.new().generate_random_bytes(16).hex_encode() if id == "legacy" else id
	if not state.has("slot_created"): state.slot_created = Time.get_datetime_string_from_system(true)
	return true

func open_queued_event() -> bool:
	if not free_to_act() or state.queue.is_empty(): return false
	var id = state.queue[0]
	if not content.events.has(id): return false
	state.queue.pop_front()
	enter_event(id)
	return true

func log_line(message: String) -> void:
	state.log.append(message)
	while state.log.size() > 100:
		state.log.pop_front()

func day() -> int:
	return int(floor(float(state.clock)/24.0))+1

func time_label() -> String:
	var hour = fmod(float(state.clock),24.0)
	return "Dia %d · %02d:%02d" % [day(),int(hour),int(fmod(hour*60,60.0))]

func advance(hours: float) -> void:
	state.clock += maxf(hours,0.0)
	state.needs.food = clampf(float(state.needs.food)-hours*1.2,0,100)
	state.needs.water = clampf(float(state.needs.water)-hours*1.7,0,100)
	state.needs.rest = clampf(float(state.needs.rest)-hours*1.0,0,100)
	if not state.flags.get("finished",false):
		var stage = mini(3,int(floor((day()-1)/5.0)))
		if stage > int(state.world_stage):
			state.world_stage = stage
			log_line("Notícias: Varen amplia suas forças. Ameaça %d/3." % stage)
	var keep: Array = []
	for pending in state.pending:
		if float(pending.at) <= float(state.clock):
			state.queue.append(pending.event)
		else:
			keep.append(pending)
	state.pending = keep

func get_qty(id: String) -> int:
	if not content.items.has(id):
		return 0
	return int(state.supplies.get(id,0)) if content.items[id].get("type","")=="supply" or content.items[id].get("type","")=="material" else int(state.inventory.get(id,0))

func add_item(id: String, qty: int) -> bool:
	if not content.items.has(id) or qty == 0:
		return false
	var bag: Dictionary = state.supplies if content.items[id].get("type","") in ["supply","material"] else state.inventory
	if int(bag.get(id,0)) + qty < 0: return false
	bag[id] = int(bag.get(id,0))+qty
	return true

func weight(shared: bool = false) -> float:
	var result = 0.0
	var bag: Dictionary = state.supplies if shared else state.inventory
	for id in bag:
		if content.items.has(id):
			result += float(content.items[id].weight)*int(bag[id])
	return result

func capacity() -> float:
	return 15.0 + 2.0*int(state.hero.attrs.FOR)

func gain_xp(amount: int) -> void:
	if amount <= 0: return
	state.hero.xp += amount
	while int(state.hero.xp) >= int(state.hero.level)*100:
		state.hero.xp -= int(state.hero.level)*100
		state.hero.level += 1
		state.hero.points += 3
		log_line("Nível %d! Você recebeu 3 pontos de atributo." % int(state.hero.level))
		progression.record(state, "nivel", "Alcançou o nível %d." % int(state.hero.level), "xp")

func improve(attr: String, spend: bool = true) -> bool:
	if not ATTRS.has(attr) or (spend and int(state.hero.points)<=0):
		return false
	if spend:
		state.hero.points -= 1
	state.hero.attrs[attr] += 1
	state.hero.max_hp = characters.derived(state.hero.attrs,state.hero.get("traits", [])).hp + acquired_hp()
	state.hero.max_mana = 4*int(state.hero.attrs.INT)+2*int(state.hero.attrs.VON)
	state.hero.max_energy = 30+3*int(state.hero.attrs.CON)+2*int(state.hero.attrs.FOR)
	state.hero.agi = int(state.hero.attrs.AGI)
	return true

func train(attr: String) -> bool:
	if not ATTRS.has(attr) or not free_to_act() or int(state.training_day)==day() or state.hero.status!="alive":
		return false
	state.training_day = day()
	advance(3)
	improve(attr,false)
	gain_xp(10)
	log_line("Treinamento: +1 " + attr)
	return true

func proficiency_xp(id: String, amount: int) -> int:
	if not state.hero.get("proficiencies", {}).has(id): return 0
	var before = proficiencies.rank(int(state.hero.proficiencies[id].xp)).name
	var earned = proficiencies.grant(state.hero, id, amount, day())
	var after = proficiencies.rank(int(state.hero.proficiencies[id].xp)).name
	if earned > 0 and before != after:
		progression.record(state, "proficiencia", "%s: %s." % [proficiencies.data.proficiencies[id].name, after], id)
	return earned

func train_proficiency(id: String) -> bool:
	if not free_to_act() or state.hero.status != "alive" or not state.hero.proficiencies.has(id) or int(state.hero.proficiency_training_day) == day(): return false
	if proficiency_xp(id, int(proficiencies.data.training_xp)) <= 0: return false
	state.hero.proficiency_training_day = day()
	advance(3)
	log_line("Treinamento: " + str(proficiencies.data.proficiencies[id].name))
	return true

func discover_skill(id: String, mentor: String) -> bool:
	if not proficiencies.data.skills.has(id) or mentor != proficiencies.data.skills[id].get("mentor", ""): return false
	var h: Dictionary = state.hero
	if h.known_skills.has(id): return false
	h.known_skills.append(id)
	if mentor != "" and not h.mentors.has(mentor): h.mentors.append(mentor)
	var proficiency = str(proficiencies.data.skills[id].get("proficiency", ""))
	if proficiency != "":
		proficiencies.acquire(h, proficiency)
		proficiency_xp(proficiency, int(proficiencies.data.skills[id].get("mentor_xp",0)))
	progression.record(state, "descoberta", "Descobriu " + str(proficiencies.data.skills[id].name) + ".", mentor)
	return true

func learning_requirements(id: String) -> Array:
	if not proficiencies.data.skills.has(id): return []
	return learning.evaluate(state, proficiencies.data.skills[id])

func can_learn(id: String) -> bool:
	if not free_to_act() or state.hero.status != "alive" or not proficiencies.data.skills.has(id) or not state.hero.known_skills.has(id) or state.hero.skills.has(id): return false
	for requirement in learning_requirements(id):
		if not requirement.ok: return false
	return true

func learn_skill(id: String) -> bool:
	if not can_learn(id): return false
	var definition: Dictionary = proficiencies.data.skills[id]
	state.gold -= int(definition.get("gold",0))
	for item in definition.get("items", {}): add_item(item, -int(definition.items[item]))
	advance(float(definition.get("hours",0)))
	state.hero.skills.append(id)
	progression.record(state, "habilidade", "Aprendeu " + str(definition.name) + ".", str(definition.get("mentor", "")))
	log_line("Habilidade aprendida: " + str(definition.name))
	return true

func acquired_hp() -> int:
	var total = 0
	for entry in state.hero.get("acquired_traits", []):
		total += int(entry.effect.get("max_hp", 0))
	return total

func grant_trait(id: String, source: String) -> bool:
	if not proficiencies.data.traits.has(id): return false
	for entry in state.hero.acquired_traits:
		if entry.id == id: return false
	var definition: Dictionary = proficiencies.data.traits[id]
	state.hero.acquired_traits.append({"id":id, "source":source, "clock":float(state.clock), "description":definition.description, "effect":{"max_hp":int(definition.max_hp)}, "duration":"permanent"})
	state.hero.max_hp = characters.derived(state.hero.attrs, state.hero.get("traits", [])).hp + acquired_hp()
	progression.record(state, "caracteristica", "Adquiriu " + str(proficiencies.data.traits[id].name) + ".", source)
	return true

func remove_trait(id: String, source: String) -> bool:
	for i in range(state.hero.acquired_traits.size()):
		if state.hero.acquired_traits[i].id == id:
			state.hero.acquired_traits.remove_at(i)
			state.hero.max_hp = characters.derived(state.hero.attrs, state.hero.get("traits", [])).hp + acquired_hp()
			state.hero.hp = mini(int(state.hero.hp), int(state.hero.max_hp))
			progression.record(state, "caracteristica", "Perdeu " + str(proficiencies.data.traits[id].name) + ".", source)
			return true
	return false

func free_to_act() -> bool:
	return state.battle.is_empty() and state.event == ""

func meets(req: Dictionary) -> bool:
	if req.has("attribute") and int(state.hero.attrs.get(req.attribute,0)) < int(req.get("min",0)):
		return false
	if int(state.gold)<int(req.get("gold",0)) or int(state.hero.level)<int(req.get("level",0)):
		return false
	if req.has("flag") and not state.flags.get(req.flag,false):
		return false
	if req.has("not_skill") and state.hero.skills.has(req.not_skill):
		return false
	return true

func requirement_text(req: Dictionary) -> String:
	var bits: Array[String] = []
	if req.has("attribute"):
		bits.append("%s ≥ %d" % [req.attribute,int(req.get("min",0))])
	if req.has("gold"):
		bits.append("%d moedas" % int(req.gold))
	if req.has("level"):
		bits.append("nível %d" % int(req.level))
	if req.has("flag"):
		bits.append("informação necessária")
	if req.has("not_skill"):
		bits.append("técnica ainda não aprendida")
	return " · ".join(bits)

func apply_effects(effects: Array) -> void:
	for e in effects:
		if e.has("gold"):
			state.gold = maxi(0,int(state.gold)+int(e.gold))
		if e.has("xp"):
			gain_xp(int(e.xp))
		if e.has("flag"):
			state.flags[e.flag] = e.get("value",true)
		if e.has("relation"):
			state.relations[e.relation] = clampi(int(state.relations.get(e.relation,50))+int(e.get("delta",0)),0,100)
		if e.has("reputation"):
			state.reputation += int(e.reputation)
		if e.has("item"):
			add_item(e.item,int(e.get("qty",1)))
		if e.has("schedule"):
			state.pending.append({"event":e.schedule,"at":float(state.clock)+float(e.get("hours",0))})
		elif e.has("hours"):
			advance(float(e.hours))
		if e.has("skill") and not state.hero.skills.has(e.skill):
			state.hero.skills.append(e.skill)
			progression.record(state, "habilidade", "Aprendeu " + str(SKILLS[e.skill].name) + ".", state.event)
		if e.has("discover_skill"): discover_skill(e.discover_skill, e.get("mentor", ""))
		if e.has("acquire_proficiency") and proficiencies.acquire(state.hero, e.acquire_proficiency): progression.record(state, "proficiencia", "Aprendeu " + str(proficiencies.data.proficiencies[e.acquire_proficiency].name) + ".", state.event)
		if e.has("proficiency_xp"): proficiency_xp(e.proficiency_xp.id, int(e.proficiency_xp.amount))
		if e.has("grant_trait"): grant_trait(e.grant_trait, state.event)
		if e.has("remove_trait"): remove_trait(e.remove_trait, state.event)

func enter_event(id: String) -> void:
	if id == "" or not content.events.has(id):
		state.event = ""
		return
	state.event = id
	var event = content.events[id]
	if not state.has("entered"): state.entered={}
	if not event.get("once",false) or not state.entered.get(id,false):
		state.entered[id]=true
		apply_effects(event.get("on_enter",[]))
	log_line(event.title)
	progression.record(state, "narrativa", str(event.title), id)

func choose(index: int) -> bool:
	if state.event=="" or not state.battle.is_empty():
		return false
	var id = state.event
	var event = content.events[id]
	if index<0 or index>=event.choices.size():
		return false
	var choice: Dictionary = event.choices[index]
	if not meets(choice.get("requires",{})):
		return false
	if not choice.get("repeat",false):
		state.visited[id] = true
	apply_effects(choice.get("effects",[]))
	log_line("Escolha: " + choice.label)
	state.event = ""
	if choice.has("test"):
		var r = roll(choice.test.attribute,int(choice.test.dc))
		log_line("D20: %d + (%d) = %d (CD %d) — %s" % [r.die,r.mod,r.total,r.dc,"sucesso" if r.success else "fracasso"])
		if r.success:
			enter_event(choice.get("success",""))
		elif choice.has("failure_encounter"):
			start_battle(choice.failure_encounter)
		else:
			enter_event(choice.get("failure",""))
	elif choice.has("encounter"):
		start_battle(choice.encounter)
	else:
		enter_event(choice.get("next",""))
	return true

func open_event(id: String) -> bool:
	if not free_to_act() or not any_alive() or not content.events.has(id):
		return false
	if content.events[id].get("once",false) and state.visited.get(id,false):
		return false
	if id=="finale" and state.flags.get("finished",false):
		return false
	enter_event(id)
	return true

func travel(id: String) -> bool:
	if not free_to_act() or not content.locations[state.location].routes.has(id) or weight()>capacity()*1.25 or weight(true)>90.0 or not any_alive():
		return false
	advance(float(content.locations[state.location].routes[id]))
	state.location = id
	log_line("Chegada: " + content.locations[id].name)
	if rng.randf()<0.2 and content.encounters.has("road"):
		start_battle("road")
	return true

func consume(id: String) -> bool:
	if not free_to_act() or get_qty(id)<1:
		return false
	match id:
		"ration": state.needs.food=clampf(float(state.needs.food)+30,0,100)
		"water": state.needs.water=clampf(float(state.needs.water)+35,0,100)
		"potion":
			if state.hero.status!="alive": return false
			var before_hp = int(state.hero.hp)
			state.hero.hp=mini(int(state.hero.max_hp),before_hp+35+proficiencies.modifier(state.hero,"medicine"))
			if int(state.hero.hp)>before_hp: proficiency_xp("medicine", int(proficiencies.data.practice_xp))
		_: return false
	add_item(id,-1)
	return true

func rest() -> bool:
	if not free_to_act() or not any_alive():
		return false
	advance(8)
	state.needs.rest=100.0
	for a in allies():
		if a.status in ["alive","stable"]:
			a.status="alive"
			a.hp=mini(int(a.max_hp),maxi(1,int(a.hp))+int(a.max_hp*0.4))
			a.energy=a.get("max_energy",60)
			a.mana=a.get("max_mana",40)
	log_line("A equipe descansou por oito horas.")
	return true

func price(id: String) -> int:
	var factor = 1.0+float(state.world_stage)*0.15
	if state.flags.get("discount",false): factor*=0.9
	return maxi(1,int(round(float(content.items[id].price)*factor)))

func buy(id: String) -> bool:
	if not free_to_act() or state.location!="eldoria" or not content.items.has(id) or int(state.stock.get(id,0))<1 or int(state.gold)<price(id):
		return false
	state.gold-=price(id)
	state.stock[id]-=1
	add_item(id,1)
	return true

func sell(id: String) -> bool:
	if not free_to_act() or state.location!="eldoria" or get_qty(id)<1 or id==state.hero.weapon:
		return false
	add_item(id,-1)
	state.gold+=maxi(1,int(price(id)*0.5))
	state.stock[id]=int(state.stock.get(id,0))+1
	return true

func equip(id: String) -> bool:
	if not free_to_act() or not content.items.has(id) or get_qty(id)<1:
		return false
	var item = content.items[id]
	if item.get("type","")!="weapon" or int(state.hero.attrs.get(item.get("attribute","FOR"),0))<int(item.get("requirement",0)):
		return false
	state.hero.weapon=id
	return true

func practice_alchemy() -> bool:
	if not free_to_act() or state.hero.status!="alive" or get_qty("herb")<1:
		return false
	add_item("herb",-1)
	advance(2)
	state.hero.alchemy+=1
	proficiency_xp("alchemy", int(proficiencies.data.practice_xp))
	log_line("Prática de alquimia: %d" % int(state.hero.alchemy))
	return true

func craft(id: String) -> bool:
	if not free_to_act() or state.hero.status!="alive": return false
	var herbs_needed = 1 if proficiencies.modifier(state.hero, "alchemy") >= 1 else 2
	if id=="potion" and get_qty("herb")>=herbs_needed:
		add_item("herb",-herbs_needed)
		add_item("potion",1)
		advance(2)
		state.hero.alchemy+=1
		proficiency_xp("alchemy", int(proficiencies.data.practice_xp))
		return true
	if id=="elixir" and state.flags.get("recipe",false) and int(state.hero.alchemy)>=3 and int(state.hero.attrs.INT)>=12 and get_qty("herb")>=5 and get_qty("crystal")>=3 and get_qty("essence")>=1:
		add_item("herb",-5)
		add_item("crystal",-3)
		add_item("essence",-1)
		add_item("elixir",1)
		proficiency_xp("alchemy", int(proficiencies.data.practice_xp))
		advance(24)
		return true
	return false

func revive(id: String, ritual: bool=false) -> bool:
	if not free_to_act() or not any_alive(): return false
	var target = find_actor(id)
	if target.is_empty() or target.side!="ally" or target.status!="dead": return false
	if ritual:
		if not state.flags.get("ritual",false) or get_qty("essence")<1 or get_qty("crystal")<2: return false
		var caster_ok = false
		for a in allies():
			if a.status=="alive" and int(a.mana)>=30 and (a.id=="helena" or (a.id=="hero" and int(a.attrs.INT)>=12)):
				a.mana-=30
				caster_ok=true
				break
		if not caster_ok: return false
		add_item("essence",-1)
		add_item("crystal",-2)
		advance(6)
	else:
		if get_qty("elixir")<1: return false
		add_item("elixir",-1)
	target.status="alive"
	target.hp=maxi(1,int(target.max_hp*0.3))
	target.successes=0
	target.failures=0
	log_line(target.name+" retornou à vida.")
	return true

func allies() -> Array:
	return [state.hero]+state.companions

func any_alive() -> bool:
	for a in allies():
		if a.status=="alive": return true
	return false

func actors() -> Array:
	return allies()+state.battle.get("enemies",[])

func find_actor(id: String) -> Dictionary:
	for a in actors():
		if a.id==id: return a
	return {}

func start_battle(id: String) -> void:
	if not content.encounters.has(id) or not any_alive(): return
	var e = content.encounters[id]
	var enemies: Array = []
	for key in e.enemies:
		var template = content.enemies[key]
		var bonus = int(state.world_stage)*5 if key=="varen" else 0
		var a = actor("enemy_"+str(enemies.size()),template.name,int(template.hp)+bonus,int(template.attack),int(template.agi),template.row,"enemy")
		a.behavior=template.get("behavior","aggressive")
		enemies.append(a)
	state.battle={"id":id,"enemies":enemies,"order":[],"index":0,"round":1}
	var sortable: Array = []
	for a in actors():
		if a.status in ["alive","down"]:
			var value = int(a.agi)+rng.randi_range(1,20)
			if a.id=="hero": value+=int(state.hero.attrs.PER)
			a.initiative=value
			a.guard=false
			sortable.append(a)
	sortable.sort_custom(func(a,b): return int(a.initiative)>int(b.initiative))
	for a in sortable: state.battle.order.append(a.id)
	state.event=""
	log_line("Combate: "+e.name)
	begin_turn()

func current_actor() -> Dictionary:
	if state.battle.is_empty(): return {}
	return find_actor(state.battle.order[int(state.battle.index)])

func begin_turn() -> void:
	var a = current_actor()
	if a.is_empty(): return
	a.ap=4
	a.energy=mini(int(a.get("max_energy",60)),int(a.energy)+6)
	a.guard=false
	if a.id=="hero" and (float(state.needs.rest)<25 or weight()>capacity()): a.ap=3
	log_line("Turno de "+a.name)

func next_turn() -> void:
	if state.battle.is_empty(): return
	if check_end(): return
	state.battle.index=int(state.battle.index)+1
	if int(state.battle.index)>=state.battle.order.size():
		state.battle.index=0
		state.battle.round+=1
	begin_turn()

func valid_targets(a: Dictionary, skill: String) -> Array:
	if skill in ["guard","move","flee"]: return [a]
	var out: Array = []
	if skill in ["heal","potion","stabilize"]:
		for t in actors():
			if t.side==a.side and ((skill=="stabilize" and t.status=="down") or (skill!="stabilize" and t.status=="alive")):
				out.append(t)
		return out
	var ranged = skill in ["fire","aim"] or (a.id=="hero" and content.items[a.weapon].get("range","")=="ranged") or a.get("behavior","")=="ranged" or a.id=="helena"
	var front_exists=false
	for t in actors():
		if t.side!=a.side and t.row=="front" and t.status=="alive": front_exists=true
	for t in actors():
		if t.side!=a.side and t.status=="alive" and (ranged or (a.row=="front" and (t.row=="front" or not front_exists))): out.append(t)
	return out

func can_use(a: Dictionary, skill: String) -> bool:
	if a.is_empty() or a.status!="alive" or not SKILLS.has(skill): return false
	var s = SKILLS[skill]
	return int(a.ap)>=int(s.ap) and int(a.energy)>=int(s.energy) and int(a.mana)>=int(s.mana) and (skill!="potion" or get_qty("potion")>0)

func attack_action(skill: String,target_id: String) -> bool:
	var a=current_actor()
	if a.is_empty() or a.id!="hero" or not (state.hero.skills.has(skill) or skill in ["potion","stabilize","flee"]): return false
	return resolve_action(a,skill,target_id)

func resolve_action(a: Dictionary, skill: String, target_id: String) -> bool:
	if state.battle.is_empty() or a != current_actor() or not can_use(a,skill): return false
	var target = find_actor(target_id)
	if target.is_empty() or not valid_targets(a,skill).has(target): return false
	var s=SKILLS[skill]
	a.ap-=int(s.ap)
	a.energy-=int(s.energy)
	a.mana-=int(s.mana)
	match skill:
		"guard":
			a.guard=true
			log_line(a.name+" assume postura defensiva.")
		"move":
			a.row="back" if a.row=="front" else "front"
			log_line(a.name+" muda de fileira.")
		"heal","potion":
			if skill=="potion": add_item("potion",-1)
			var previous_hp = int(target.hp)
			var bonus = proficiencies.modifier(state.hero, "medicine") if a.id=="hero" else 0
			target.hp=mini(int(target.max_hp),int(target.hp)+(35 if skill=="potion" else 24)+bonus)
			if a.id=="hero" and int(target.hp)>previous_hp: proficiency_xp("medicine", int(proficiencies.data.practice_xp))
			log_line(target.name+" recupera vida.")
		"stabilize":
			target.status="stable"
			log_line(target.name+" foi estabilizado.")
		"flee":
			var r=roll("AGI",13)
			log_line("Fuga: D20 total %d / CD 13." % r.total)
			if r.success:
				finish_battle(false,true)
				return true
		_:
			var die=rng.randi_range(1,20)
			var hit_bonus=2
			var damage=int(a.attack)
			if a.id=="hero":
				var weapon=content.items[a.weapon]
				var attr="INT" if skill=="fire" else weapon.get("attribute","FOR")
				hit_bonus=modifier(int(a.attrs.get(attr,5)))
				var proficiency_id = "elemental" if skill=="fire" else ("bow" if weapon.get("attribute", "") == "DES" and weapon.get("range", "") == "ranged" else "melee" if weapon.get("range", "") == "melee" else "")
				if proficiency_id != "":
					hit_bonus += proficiencies.modifier(state.hero, proficiency_id)
					proficiency_xp(proficiency_id, int(proficiencies.data.practice_xp))
				damage=int(weapon.get("damage",10))+int(float(a.attrs.get(attr,5))/2.0)
				if skill=="fire": damage=25+int(float(a.attrs.INT)/2.0)
				if skill=="heavy": damage+=10
				if skill=="aim": damage+=7; hit_bonus+=3
				if float(state.needs.food)<25: damage-=3
				if float(state.needs.water)<25: hit_bonus-=2
				a.practice+=1
			if die+hit_bonus>=10 or die==20:
				if die==20: damage=int(damage*1.5)
				if target.guard: damage=int(damage*0.5)
				damage=maxi(1,damage)
				target.hp=maxi(0,int(target.hp)-damage)
				log_line("%s → %s: %d de dano%s." % [a.name,target.name,damage," crítico" if die==20 else ""])
				if int(target.hp)==0:
					target.status="dead" if target.side=="enemy" else "down"
					target.successes=0
					target.failures=0
					log_line(target.name+" caiu.")
			else:
				log_line("%s errou o ataque (D20: %d)." % [a.name,die])
	if not check_end() and int(a.ap)==0: next_turn()
	return true

func auto_turn() -> void:
	if state.battle.is_empty(): return
	var a=current_actor()
	if a.status=="down":
		var die=rng.randi_range(1,20)
		var bonus=modifier(int(state.hero.attrs.CON))+modifier(int(state.hero.attrs.VON)) if a.id=="hero" else 0
		if die+bonus>=10: a.successes+=1
		else: a.failures+=1
		log_line("Sobrevivência de %s: %d sucessos / %d falhas." % [a.name,int(a.successes),int(a.failures)])
		if int(a.successes)>=3: a.status="stable"
		if int(a.failures)>=3: a.status="dead"
		next_turn()
		return
	if a.status!="alive":
		next_turn()
		return
	if a.id=="hero": return
	var original_id=a.id
	for step in range(4):
		if state.battle.is_empty() or current_actor().id!=original_id: return
		if a.id=="helena" and can_use(a,"heal"):
			var injured: Array=[]
			for t in valid_targets(a,"heal"):
				if float(t.hp)/float(t.max_hp)<0.55: injured.append(t)
			if not injured.is_empty():
				resolve_action(a,"heal",injured[0].id)
				continue
		if a.side=="ally" and can_use(a,"stabilize") and not valid_targets(a,"stabilize").is_empty():
			resolve_action(a,"stabilize",valid_targets(a,"stabilize")[0].id)
			continue
		var targets=valid_targets(a,"strike")
		if targets.is_empty() and can_use(a,"move"):
			resolve_action(a,"move",a.id)
		elif not targets.is_empty() and can_use(a,"strike"):
			resolve_action(a,"strike",targets[rng.randi_range(0,targets.size()-1)].id)
		else:
			break
	if not state.battle.is_empty() and current_actor().id==original_id: next_turn()

func check_end() -> bool:
	if state.battle.is_empty(): return true
	var enemy_alive=false
	for a in state.battle.enemies:
		if a.status=="alive": enemy_alive=true
	if not enemy_alive:
		finish_battle(true)
		return true
	if not any_alive():
		finish_battle(false)
		return true
	return false

func finish_battle(won: bool,fled: bool=false) -> void:
	if state.battle.is_empty(): return
	var encounter=content.encounters[state.battle.id]
	state.battle={}
	for a in allies():
		a.guard=false
		if a.status=="down":
			a.status="stable" if won or fled else "dead"
		if a.status=="stable" and not won and not fled: a.status="dead"
	advance(1)
	if won:
		var reward=encounter.get("reward",{})
		state.gold+=int(reward.get("gold",0))
		gain_xp(int(reward.get("xp",0)))
		if reward.has("item"): add_item(reward.item,1)
		log_line("Vitória: +%d XP, +%d moedas." % [int(reward.get("xp",0)),int(reward.get("gold",0))])
		enter_event(encounter.get("win",""))
	elif fled:
		log_line("A equipe abandonou o confronto.")
	else:
		log_line("Derrota.")
		enter_event(encounter.get("lose","defeat"))
