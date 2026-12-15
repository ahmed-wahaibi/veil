# veil

**veil** is a KDE Plasma 6 (Wayland) lock screen that shows a **live, blurred view** of your
desktop. Videos keep playing and terminals keep scrolling behind frosted glass, and a pulse
ring around your avatar reacts as you type your password.

Your apps keep running. Unlocking still goes through KDE's own screen locker and PAM: veil
changes what is drawn, never how you authenticate.

## How it works

Stock KWin stops drawing every normal window while the session is locked, and the lock screen
can't see other windows. A live blur therefore needs small changes in two places:

| Part | What it changes |
| --- | --- |
| `kwin-patch/` | **KWin**: keeps normal windows drawn *under* the lock screen, and blurs behind the lock screen at maximum strength, whatever your blur setting is. Adds a top `LockScreenLayer`, so notifications, OSDs and full-screen windows can never draw unblurred above the lock screen. |
| `kscreenlocker-patch/` | **Greeter**: loads a custom lock screen QML from `kscreenlockerrc` `[Veil] LockScreenQml=`. If it fails to load, the greeter falls back to the built-in lock screen. |
| `lockscreen/` | The lock screen QML: the stock Plasma lock screen with a transparent window, a dark tint, and `PulseRing.qml`. |
| `shortcut/` | Meta+K → `loginctl lock-session`. Meta+L keeps working too, with the same lock screen. |

### Safety rules in the KWin patch

KWin only draws windows under the lock screen when **all** of these are true:

- `kwinrc` `[Veil] Enabled=true` (read each time the session locks)
- the blur effect is active
- a real greeter window is on screen
- no emergency "screen locker is broken" window exists

If the greeter crashes, or blur is off, KWin goes back to the stock behaviour: everything
hidden. Mixing patched and stock parts never shows your windows unblurred:

- With patched KWin and the stock greeter, the greeter is opaque and covers everything.
- With the patched greeter and stock KWin, nothing is drawn behind the lock screen, so you see black.

### Pulse ring

- Each character typed: the ring beats and sends a ripple outward.
- Text in the field: the ring breathes with a soft glow.
- Backspace: the ring contracts.
- Wrong password: red flash and the stock shake.
- Correct password: a burst of ripples, then unlock.

## Install

```sh
./build.sh --deps                 # prints the `sudo apt build-dep ...` commands needed; run them
./build.sh                        # downloads Ubuntu's kwin + kscreenlocker sources, patches, builds .debs into build/
./install.sh                      # QML + config + Meta+K shortcut, then installs the .debs (sudo) and holds them
# log out and back in
```

`build.sh` builds for the versions currently installed (checked against the `.dsc` SHA-256
sums from Launchpad). `install.sh` saves the stock `.deb`s to `~/.local/share/veil/stock-debs`
and puts the patched packages on hold, so `apt upgrade` won't replace them.

**When Ubuntu releases a new kwin or kscreenlocker:**

```sh
sudo apt-mark unhold kwin-wayland libkwin6 kwin-common kwin-data libkscreenlocker6
sudo apt upgrade
./build.sh && ./install.sh
```

## Uninstall

```sh
./uninstall.sh          # removes QML/config/shortcut and reinstalls the saved stock packages
```

## Recovery

If something goes wrong while locked, press Ctrl+Alt+F3, log in, and run
`loginctl unlock-session`. To go back to stock completely, run `./uninstall.sh` from this repo.

## Testing the lock screen without locking

```sh
/usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet --testing --shell <a shell package dir containing contents/lockscreen/>
```

## Known limitations

- The on-screen keyboard and "allowed on lock screen" overlays are drawn below the lock screen
  while veil is active.
- If the session locks before KWin's effects have loaded (for example right at login), you see
  a dark background instead of the blur.
- The patched packages need rebuilding after every Ubuntu update of kwin or kscreenlocker.

## License

GPL-2.0-or-later, like the KWin, kscreenlocker and Plasma code it modifies.
