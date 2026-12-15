# blurredlines

**blurredlines**: a KDE Plasma 6 (Wayland) lock screen that shows a **live, blurred view** of your desktop
behind a password prompt with a pulsing ring animation. Apps keep running; unlocking needs
your password (KDE's own screen locker / PAM does authentication).

## How it works

- **`kwin-patch/`**: a small KWin patch. Stock KWin stops drawing every normal window while
  the session is locked (`WindowItem::computeVisibility()`). The patch keeps them drawn
  *underneath* the lock screen, but only while a lock screen window is mapped, so a crashed
  greeter falls back to the stock "everything hidden" behaviour.
- **`lockscreen/`**: custom lock screen QML with a translucent background that KWin blurs,
  a clock, and a pulse-ring password indicator.
- **`install.sh` / `uninstall.sh`**: install or restore stock. Bound to Meta+K (Meta+L keeps the stock lock).

## Status

Work in progress.

## Recovery

If something goes wrong while locked: switch to a text console (Ctrl+Alt+F3), log in, and run
`loginctl unlock-session` (or `./uninstall.sh` from this repo to restore stock KWin).
