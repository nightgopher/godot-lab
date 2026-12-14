"""Prepare the three *staged Web copies* before Godot export.

Run with the parent of the copied game directories. The bridge uses only
fixed lifecycle events. Native and editor builds have no analytics.
"""
from pathlib import Path
import sys

def inject(root):
    changes = {}
    def insert(path, anchor, event, condition=None):
        f = root / path
        if not (f.parents[1] / 'export_presets.cfg').read_text().startswith('[preset.0]\n\nname="Web"'):
            raise ValueError('Expected a staged Web preset: ' + str(f))
        code = changes.get(f, f.read_text())
        if code.count(anchor + '\n') != 1:
            raise ValueError('Check the Web event location in ' + str(f) + ': ' + anchor)
        indent = anchor.split(anchor.lstrip())[0] + ('\t' if anchor.endswith(':') else '')
        line = indent + '_arcade_event(' + event + ')'
        if condition:
            line = indent + 'if ' + condition + ':\n\t' + line
        changes[f] = code.replace(anchor + '\n', anchor + '\n' + line + '\n')

    hud = '01-survivor/scripts/hud.gd'
    insert(hud, 'func start(is_quest: bool, hard := false):', '"start"')
    insert(hud, 'func heading(next: Screen, title: String, note: String):', '"pause"')
    insert(hud, 'func resume():', '"resume"')
    insert(hud, 'func finish(won: bool, title: String, summary: String):', '"win" if won else "lose"')
    insert(hud, 'func restart(direct: bool):', '"exit"', 'not direct')

    bakery = '02-tower-defense/scripts/main.gd'
    insert(bakery, 'func begin(stage: int) -> void:', '"start"')
    insert(bakery, 'func home() -> void:', '"exit"')
    insert(bakery, 'func _effect(kind: String, point: Vector2, text: String) -> void:', 'kind', 'kind in ["win", "lose"]')
    insert(bakery, '\t\tpaused = true', '"pause"')
    insert(bakery, '\t\tpaused = not paused', '"pause" if paused else "resume"')
    insert(bakery, '\t\t\tpaused = false', '"resume"')

    battle = '03-deepfront/scripts/battle.gd'
    insert(battle, '\tstate=State.LANDING', '"start"')
    insert(battle, '\tstate=State.RESULT', '"win" if win else "lose"')
    insert(battle, '\tstate=State.DOCK', '"exit"')
    insert('03-deepfront/scripts/main.gd', '\toverlay=name_id', '"resume" if overlay=="" else "pause"')
    for f, code in changes.items():
        if 'func _arcade_event(' in code:
            raise ValueError('Already instrumented: ' + str(f))
    for f, code in changes.items():
        # main.gd of Deepfront inherits battle.gd.
        if f.parent.parent.name != '03-deepfront' or f.name == 'battle.gd':
            code += """

func _arcade_event(event: String) -> void:
	if OS.has_feature("web"):
		var bridge = JavaScriptBridge.get_interface("arcadeStats")
		if bridge != null:
			bridge.signalGame(event)
"""
        f.write_text(code)

if __name__ == '__main__':
    inject(Path(sys.argv[1]))
