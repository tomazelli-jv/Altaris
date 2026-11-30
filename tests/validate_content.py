"""Static checks for campaign references and project file paths; does not execute Godot."""
import json, re, pathlib
ROOT = pathlib.Path(__file__).resolve().parents[1]
client = ROOT / 'client'
c = json.loads((client/'data/campaign.json').read_text(encoding='utf-8'))
checks = 0

def check(condition, name):
    global checks
    assert condition, name
    checks += 1

check(c['start'] in c['locations'], 'start')
check(c['opening'] in c['events'], 'opening')
for k, loc in c['locations'].items():
    for target, hours in loc['routes'].items():
        check(target in c['locations'] and hours > 0, f'route {k} -> {target}')
    for e in loc['events']:
        check(e in c['events'], f'location {k}: event {e}')
for k, encounter in c['encounters'].items():
    check(bool(encounter['enemies']), k)
    for e in encounter['enemies']:
        check(e in c['enemies'], f'encounter {k}: enemy {e}')
    for prop in ('win','lose'):
        check(not encounter.get(prop) or encounter[prop] in c['events'], f'{k}: {prop}')
    check('item' not in encounter['reward'] or encounter['reward']['item'] in c['items'], f'{k}: reward')
attrs={'FOR','AGI','CON','DES','INT','PER','CAR','VON'}
skills={'strike','heavy','fire','aim','heal','guard','move','potion','stabilize','flee'}
for k, cls in c['classes'].items():
    check(cls['weapon'] in c['items'], f'{k}: weapon')
    check(set(cls['skills'])<=skills, f'{k}: skills')
for k, event in c['events'].items():
    check(bool(event['choices']), f'{k}: choices')
    for choice in event['choices']:
        for prop in ('next','success','failure'):
            check(not choice.get(prop) or choice[prop] in c['events'], f'{k}: {prop}')
        for prop in ('encounter','failure_encounter'):
            check(not choice.get(prop) or choice[prop] in c['encounters'], f'{k}: {prop}')
        for prop in ('test','requires'):
            if 'attribute' in choice.get(prop,{}):
                check(choice[prop]['attribute'] in attrs, f'{k}: attribute')
        for effect in event.get('on_enter',[])+choice.get('effects',[]):
            for prop, table in [('item',c['items']),('schedule',c['events']),('skill',skills)]:
                check(prop not in effect or effect[prop] in table, f'{k}: {prop}')
for file in [client/'project.godot', client/'main.tscn', *client.rglob('*.gd')]:
    for path in re.findall(r'"res://([^"\n]+)"',file.read_text(encoding='utf-8')):
        check((client/path).exists(), f'{file.name}: {path}')
print(f'{checks} verificações estáticas aprovadas. Godot não foi executado por este script.')
