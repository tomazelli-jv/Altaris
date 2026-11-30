extends SceneTree
## Execute com: godot --headless --path client --script res://tests/smoke.gd
const Rules = preload("res://scripts/game.gd")
var failures = 0
var checks = 0
func check(condition: bool, message: String) -> void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FALHA: "+message)
	else:
		print("OK: "+message)

func _initialize():
	call_deferred("run_tests")

func run_tests():
	var g=Rules.new()
	g.persistence_enabled=false
	g.rng.seed=42
	var identity={"name":"Teste","race":"Humano","class_name":"Guerreiro","background":"","attrs":{"FOR":12,"AGI":8,"CON":8,"DES":8,"INT":8,"PER":5,"CAR":10,"VON":5}}
	var data=g.content.duplicate(true)
	check(not data.is_empty(),"conteúdo padrão")
	g.new_game(identity,data)
	check(g.state.hero.level==1 and g.state.event=="arrival","campanha criada")
	check(g.choose(0) and g.free_to_act(),"escolha inicial")
	check(g.modifier(15)==4 and g.modifier(5)==0,"modificadores D20")
	check(not g.meets({"attribute":"CAR","min":15}),"requisito fixo bloqueado")
	for i in range(20):
		var r=g.roll("CAR",15)
		check(r.die>=1 and r.die<=20 and r.total==r.die+r.mod,"rolagem D20 dentro dos limites")
	g.gain_xp(100)
	check(g.state.hero.level==2 and g.state.hero.points==3,"progressão de nível")
	check(g.improve("CAR") and g.state.hero.attrs.CAR==11,"distribuição de atributo")
	var old_time=g.state.clock
	check(not g.train("INVALIDO") and g.state.clock==old_time and g.state.training_day==-1,"treino inválido não consome tempo nem limite diário")
	check(g.get_qty("item_inexistente")==0 and not g.consume("item_inexistente"),"item desconhecido é recusado")
	check(g.train("INT") and g.state.clock==old_time+3,"treinamento com tempo")
	check(not g.train("INT"),"limite diário")
	g.add_item("herb",2)
	var potions=g.get_qty("potion")
	check(g.craft("potion") and g.get_qty("potion")==potions+1,"fabricação")
	g.apply_effects([{"schedule":"prisoner_lost","hours":1}])
	g.advance(1)
	check(g.state.queue.has("prisoner_lost"),"consequência futura")
	g.start_battle("bandits")
	check(g.state.battle.order.size()==5,"iniciativa de todos os atores")
	var active=g.current_actor()
	var inactive={}
	for candidate in g.actors():
		if candidate.id!=active.id and candidate.status=="alive":
			inactive=candidate
			break
	var old_ap=inactive.ap
	check(not g.resolve_action(inactive,"guard",inactive.id) and inactive.ap==old_ap,"ator fora do turno não pode agir nem gastar PA")
	var hero=g.state.hero
	check(g.valid_targets(hero,"strike").size()==1,"ataque corpo a corpo bloqueia retaguarda")
	check(g.valid_targets(hero,"fire").size()==2,"ataque à distância alcança retaguarda")
	var count=0
	while not g.state.battle.is_empty() and count<100:
		var a=g.current_actor()
		if a.id=="hero" and a.status=="alive":
			var targets=g.valid_targets(a,"strike")
			if g.can_use(a,"strike") and not targets.is_empty(): g.attack_action("strike",targets[0].id)
			else: g.next_turn()
		else: g.auto_turn()
		count+=1
	check(g.state.battle.is_empty(),"combate termina sem travamento")
	var ui=load("res://main.tscn").instantiate()
	root.add_child(ui)
	check(ui.get_child_count()>0,"interface inicial criada")
	ui.queue_free()
	print("%d verificações; %d falhas." % [checks,failures])
	quit(1 if failures>0 else 0)
