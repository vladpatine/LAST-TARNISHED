#!/usr/bin/env python3
"""Instrument only the disposable CI workspace; never shipped in player APKs."""
from pathlib import Path

def edit(path, needle, new):
    p = Path(path)
    current = p.read_text(encoding="utf-8")
    if current.count(needle) != 1:
        raise SystemExit(f"Cannot identify one CI hook in {path}")
    p.write_text(current.replace(needle, new), encoding="utf-8")

p = "scripts/progression/forest_run.gd"
needle = "\tbutton.pressed.connect(action)\n"
edit(p, needle, needle + """
	if caption == "Войти в лес" or caption == "Продолжить от костра":
		_ci_report_button.call_deferred(button, "NEW" if caption == "Войти в лес" else "CONTINUE")

func _ci_report_button(button: Button, kind: String) -> void:
	for i in 3:
		await get_tree().process_frame
	if is_instance_valid(button) and button.is_visible_in_tree():
		if kind == "NEW":
			for sibling in button.get_parent().get_children():
				if sibling is Button and sibling.text == "Продолжить от костра":
					return
		# Drive the same signal as the menu, without relying on emulator touch coordinates.
		print("LT_CI ", kind)
		await get_tree().create_timer(1.0).timeout
		if is_instance_valid(button) and button.is_visible_in_tree():
			button.pressed.emit()
""")
p = "scripts/progression/act_director.gd"
needle = "\tencounter = \"\"\n\nfunc _resume_act() -> void:"
edit(p,needle, "\tencounter = \"\"\n\tprint(\"LT_CI PLAYING \", act.checkpoint)\n\nfunc _resume_act() -> void:")
needle = "\tif not act.load_slot():\n\t\treturn\n\tloot.restore()"
edit(p,needle,"\tif not act.load_slot():\n\t\treturn\n\tprint(\"LT_CI RESUMED \", act.checkpoint)\n\tloot.restore()")
