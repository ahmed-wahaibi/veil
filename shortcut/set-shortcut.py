#!/usr/bin/env python3
"""Register (or clear) the veil lock shortcut with KDE's global shortcut service over D-Bus,
the same way System Settings > Shortcuts does for application shortcuts.
Usage: set-shortcut.py Meta+K | set-shortcut.py --clear"""
import sys
from gi.repository import Gio, GLib

COMPONENT = 'veil-lock.desktop'
ACTION = ['veil-lock.desktop', '_launch', 'Lock Screen (veil)', 'Lock Screen (veil)']
MODS = {'meta': 0x10000000, 'ctrl': 0x04000000, 'alt': 0x08000000, 'shift': 0x02000000}

def keycode(spec):
    code = 0
    *mods, key = spec.split('+')
    for m in mods:
        code |= MODS[m.lower()]
    if len(key) != 1 or not key.isalnum():
        raise SystemExit(f'unsupported key: {key}')
    return code | ord(key.upper())

bus = Gio.bus_get_sync(Gio.BusType.SESSION)
def call(method, sig, args, reply=None):
    return bus.call_sync('org.kde.kglobalaccel', '/kglobalaccel', 'org.kde.KGlobalAccel', method,
                         GLib.Variant(sig, args), GLib.VariantType(reply) if reply else None, 0, -1, None)

keys = [] if sys.argv[1:] == ['--clear'] else [keycode(sys.argv[1] if len(sys.argv) > 1 else 'Meta+K')]
call('doRegister', '(as)', (ACTION,))
# flags: SetPresent (2) | NoAutoloading (4)
call('setShortcutKeys', '(asa(ai)u)', (ACTION, [([k, 0, 0, 0],) for k in keys], 6), '(a(ai))')
if not keys:
    call('unregister', '(ss)', (ACTION[0], ACTION[1]), '(b)')
print('cleared' if not keys else f'set {sys.argv[1] if len(sys.argv) > 1 else "Meta+K"}')
