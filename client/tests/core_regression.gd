extends SceneTree
const Rules = preload("res://scripts/game.gd")
var checks := 0
var failures := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: print("OK: " + message)
	else:
		failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	var g = Rules.new()
	g.persistence_enabled = false
	g.rng.seed = 42
	var identity = {"name":"Teste","race":"Humano","class_name":"Guerreiro","background":"","attrs":{"FOR":12,"AGI":8,"CON":8,"DES":8,"INT":8,"PER":5,"CAR":10,"VON":5}}
	g.new_game(identity,g.content)
	g.choose(0)
	var before = g.get_qty("herb")
	check(g.add_item("herb",2) and g.get_qty("herb") == before + 2, "adição de materiais")
	check(not g.add_item("herb",-999) and g.get_qty("herb") == before + 2, "remoção excessiva sem efeitos")
	check(not g.add_item("inexistente",1) and not g.consume("inexistente"), "item desconhecido recusado")
	var potions = g.get_qty("potion")
	check(g.craft("potion") and g.get_qty("herb") == before and g.get_qty("potion") == potions+1, "fabricação consome materiais")
	var gold = g.state.gold
	g.state.gold = 0
	var stock = g.state.stock.potion
	check(not g.buy("potion") and g.state.stock.potion == stock, "compra sem saldo não altera estoque")
	g.state.gold = gold
	g.state.stock.potion = 0
	check(not g.buy("potion") and g.state.gold == gold, "estoque insuficiente não altera saldo")
	g.state.stock.potion = stock
	check(g.buy("potion") and g.state.gold < gold, "compra válida")
	check(g.sell("potion"), "venda válida")
	check(g.capacity() == 39.0 and g.weight() >= 0, "capacidade e peso")
	g.start_battle("bandits")
	var hero = g.state.hero
	g.state.battle.index = g.state.battle.order.find("hero")
	g.begin_turn()
	var target = g.valid_targets(hero,"strike")[0]
	var energy = hero.energy
	check(g.resolve_action(hero,"strike",target.id) and hero.ap == 2 and hero.energy == energy-3, "ataque consome PA e energia")
	var before_ap = hero.ap
	check(not g.resolve_action(hero,"strike","inexistente") and hero.ap == before_ap, "alvo inválido não consome PA")
	check(g.valid_targets(hero,"strike").size() == 1 and g.valid_targets(hero,"fire").size() == 2, "restrições de fileira")
	hero.attrs.FOR = 100
	target.hp = 1
	hero.ap = 4
	check(g.resolve_action(hero,"strike",target.id) and target.hp == 0 and target.status == "dead", "dano reduz HP ao mínimo e derrota inimigo")
	g.state.battle.index = g.state.battle.order.find("hero")
	hero.ap = 4
	hero.mana = 40
	var ranged = g.valid_targets(hero,"fire")
	check(not ranged.is_empty() and g.resolve_action(hero,"fire",ranged[0].id) and hero.mana == 25, "habilidade consome mana")
	if not g.state.battle.is_empty():
		var old_gold = g.state.gold
		g.finish_battle(true)
		var rewarded = g.state.gold
		g.finish_battle(true)
		check(rewarded > old_gold and g.state.gold == rewarded, "recompensa não duplicada")
	else: check(false,"combate disponível para testar recompensa")
	if g.state.event != "": g.choose(0)
	var ally = g.state.companions[0]
	ally.status = "dead"
	ally.hp = 0
	g.add_item("elixir",1)
	check(g.revive(ally.id) and ally.status == "alive" and ally.hp > 0, "ressurreição com elixir")
	g.start_battle("bandits")
	hero.status = "down"
	hero.hp = 0
	hero.attrs.CON = 100
	hero.attrs.VON = 100
	for step in range(3):
		g.state.battle.index = g.state.battle.order.find("hero")
		g.auto_turn()
	check(hero.status == "stable" and hero.successes == 3, "três sucessos estabilizam")
	hero.status = "down"
	hero.successes = 0
	hero.failures = 0
	hero.attrs.CON = -100
	hero.attrs.VON = -100
	for step in range(3):
		g.state.battle.index = g.state.battle.order.find("hero")
		g.auto_turn()
	check(hero.status == "dead" and hero.failures == 3, "três falhas causam morte")
	print("%d verificações; %d falhas." % [checks, failures])
	quit(1 if failures else 0)
