# GUI Automation & Computer-Use on Umbriel Wayland

Reference notes for driving GUI applications, capturing screenshots, and
injecting mouse/keyboard input on this machine (`Desktop`).

## Environment Summary

| Property | Value |
|----------|-------|
| Compositor | Umbriel (wlroots + SceneFX) on Wayland |
| Shell | Mandara (bar, dock, launcher, OSDs, notifications) |
| XWayland | Spawned by Umbriel's wrapper; only X11 clients see it |
| Orca CLI Shim | `ORCA_CLI_COMMAND=/home/kbb/.config/orca/linux-orca-cli-shim/orca` |
| Portals | `xdg-desktop-portal-umbriel` (ScreenCast, Screenshot, GlobalShortcuts, InputCapture), GTK (FileChooser, Settings), GNOME Keyring (Secret) |

Query the current output layout instead of assuming monitor coordinates:

```bash
mandara msg display list
mandara msg compositor monitors
```

---

## 1. Limitations of `orca computer` on Umbriel Wayland

1. **AT-SPI visibility (`list apps`, `window list`, `snapshot`)**:
   - `orca-computer-use-linux` discovers applications through AT-SPI
     (`Atspi.get_desktop(0)`). The subcommands are `orca computer list apps`
     and `orca computer window list` (`list windows` is not valid).
   - Native GTK/Qt apps register automatically, but Electron/Chromium apps
     (including AppImages running through `appimage-run` or `bwrap`) often do
     not appear unless launched with `--force-renderer-accessibility` or
     `ACCESSIBILITY_ENABLED=1`.
2. **Screenshots (`orca computer screenshot`)**:
   - Its built-in screenshot path uses X11 `Gdk.pixbuf_get_from_window()` and
     fails on Wayland.
3. **X11 input tools (`xdotool`)**:
   - `xdotool` only sees Xwayland windows. It cannot move the global Wayland
     cursor or send input to native Wayland clients.

Use Mandara for screenshots and window discovery, and `/dev/uinput` for
input.

---

## 2. Capturing Screenshots (Non-Interactive)

Mandara takes a screenshot without a portal permission dialog:

```bash
mandara msg screenshot screen             # immediate, all outputs
mandara msg screenshot window             # focused window
mandara msg screenshot region             # snipping overlay
mandara msg screenshot screen --delay 3   # countdown first
```

The PNG is written to `~/Pictures/Screenshots/` and copied to the clipboard.
The command prints the path and dimensions.

The same capture is available over D-Bus through
`org.freedesktop.impl.portal.desktop.umbriel`. GTK's portal remains the
fallback for file chooser and settings. Do not call the COSMIC portal; the
COSMIC desktop and its portal backend are no longer installed.

Check which portal implementations are running:

```bash
busctl --user list | rg 'portal'
```

### Cropping a Screenshot

```bash
python3 - <<'PY'
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf

pb = GdkPixbuf.Pixbuf.new_from_file("/path/to/screenshot.png")
pb.new_subpixbuf(0, 0, 1280, 720).savev("/tmp/crop.png", "png", [], [])
PY
```

---

## 3. Injecting Mouse & Keyboard Input via `/dev/uinput`

Umbriel receives input through `libinput`. `/dev/uinput` is accessible
without `sudo`, but `libinput` silently ignores a virtual device unless
`udev`'s `input_id` builtin classifies it as a valid mouse
(`ID_INPUT_MOUSE=1`) or keyboard (`ID_INPUT_KEYBOARD=1`).

### Critical `udev` & `libinput` Rules

1. **Never mix `EV_ABS` and keyboard keys on one device**:
   - A hybrid device with `ABS_X`/`ABS_Y` and only a handful of keyboard
     keys is tagged with neither `ID_INPUT_MOUSE=1` nor
     `ID_INPUT_KEYBOARD=1`, so the compositor ignores it.
   - Create separate file descriptors for relative mouse, absolute mouse,
     and keyboard.
2. **Required capability bits per device**:
   - **Relative mouse (`ID_INPUT_MOUSE=1`)**:
     - `EV_SYN | EV_KEY | EV_REL`
     - Keys: `BTN_LEFT..BTN_TASK` (`0x110..0x114`)
     - Axes: `REL_X` (`0x00`), `REL_Y` (`0x01`)
   - **Absolute mouse (`ID_INPUT_MOUSE=1`)**:
     - `EV_SYN | EV_KEY | EV_ABS`
     - Property bit: `UI_SET_PROPBIT` set to `INPUT_PROP_DIRECT` (`0x01`)
     - Keys: `BTN_LEFT..BTN_TASK` only (no keyboard keys)
     - Axes: `ABS_X` (`0..width`), `ABS_Y` (`0..height`)
   - **Keyboard (`ID_INPUT_KEYBOARD=1`)**:
     - `EV_SYN | EV_KEY | EV_REP`
     - Enable standard keycodes `1..248` so the keyboard bitmask is large
       enough for `udev` to classify it.
3. **Wait for `udev` and Umbriel registration**:
   - After `ioctl(fd, UI_DEV_CREATE)`, run `udevadm settle` and sleep about
     one second before emitting events. Events sent immediately are dropped
     before Umbriel opens the `/dev/input/event*` node.
   - Verify classification with `udevadm info -q property -n /dev/input/eventX`.

### Multi-Monitor Coordinates

Coordinates are logical pixels from the top-left of each output; query the
layout with `mandara msg display list` or `mandara msg compositor monitors`.
An absolute device's `absmax` must match the output it targets. If the
cursor does not land where expected, move it with relative events first and
take a screenshot to confirm the active output. Do not assume a fixed canvas
size.

### Reusable Python `/dev/uinput` Template

```python
import os, fcntl, struct, time, subprocess

UI_SET_EVBIT   = 0x40045564
UI_SET_KEYBIT  = 0x40045565
UI_SET_RELBIT  = 0x40045566
UI_SET_ABSBIT  = 0x40045567
UI_SET_PROPBIT = 0x4004556e
UI_DEV_SETUP   = 0x405c5503
UI_ABS_SETUP   = 0x401c5504
UI_DEV_CREATE  = 0x5501
UI_DEV_DESTROY = 0x5502

EV_SYN, EV_KEY, EV_REL, EV_ABS, EV_REP = 0x00, 0x01, 0x02, 0x03, 0x14
SYN_REPORT = 0
REL_X, REL_Y = 0x00, 0x01
ABS_X, ABS_Y = 0x00, 0x01
INPUT_PROP_DIRECT = 0x01
BTN_LEFT = 0x110

def emit(fd, ev_type, code, val):
    now = time.time()
    sec = int(now)
    usec = int((now - sec) * 1_000_000)
    os.write(fd, struct.pack("llHHi", sec, usec, ev_type, code, val))

def syn(fd):
    emit(fd, EV_SYN, SYN_REPORT, 0)

def tap_key(fd, key):
    emit(fd, EV_KEY, key, 1); syn(fd); time.sleep(0.03)
    emit(fd, EV_KEY, key, 0); syn(fd); time.sleep(0.04)

def create_devices(mon_w=1920, mon_h=1080):
    # 1. Relative mouse
    fd_rel = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    for ev in (EV_SYN, EV_KEY, EV_REL):
        fcntl.ioctl(fd_rel, UI_SET_EVBIT, ev)
    for btn in range(0x110, 0x115):
        fcntl.ioctl(fd_rel, UI_SET_KEYBIT, btn)
    for rel in (REL_X, REL_Y):
        fcntl.ioctl(fd_rel, UI_SET_RELBIT, rel)
    fcntl.ioctl(fd_rel, UI_DEV_SETUP, struct.pack("HHHH80sI", 0x03, 0xbeef, 0xdead, 1, b"virt-rel-mouse", 0))
    fcntl.ioctl(fd_rel, UI_DEV_CREATE)

    # 2. Direct absolute mouse (match the target output)
    fd_abs = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    for ev in (EV_SYN, EV_KEY, EV_ABS):
        fcntl.ioctl(fd_abs, UI_SET_EVBIT, ev)
    for btn in range(0x110, 0x115):
        fcntl.ioctl(fd_abs, UI_SET_KEYBIT, btn)
    for axis, max_v in ((ABS_X, mon_w), (ABS_Y, mon_h)):
        fcntl.ioctl(fd_abs, UI_SET_ABSBIT, axis)
        fcntl.ioctl(fd_abs, UI_ABS_SETUP, struct.pack("Hxxiiiiii", axis, 0, 0, max_v, 0, 0, 0))
    fcntl.ioctl(fd_abs, UI_SET_PROPBIT, INPUT_PROP_DIRECT)
    fcntl.ioctl(fd_abs, UI_DEV_SETUP, struct.pack("HHHH80sI", 0x03, 0xbeef, 0xdeae, 1, b"virt-abs-mouse", 0))
    fcntl.ioctl(fd_abs, UI_DEV_CREATE)

    # 3. Full keyboard (keys 1..248 so udev tags ID_INPUT_KEYBOARD=1)
    fd_kbd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    for ev in (EV_SYN, EV_KEY, EV_REP):
        fcntl.ioctl(fd_kbd, UI_SET_EVBIT, ev)
    for k in range(1, 249):
        fcntl.ioctl(fd_kbd, UI_SET_KEYBIT, k)
    fcntl.ioctl(fd_kbd, UI_DEV_SETUP, struct.pack("HHHH80sI", 0x03, 0xbeef, 0xdeaf, 1, b"virt-keyboard", 0))
    fcntl.ioctl(fd_kbd, UI_DEV_CREATE)

    subprocess.run(["udevadm", "settle"], check=False)
    time.sleep(1.0)
    return fd_rel, fd_abs, fd_kbd
```

---

## 4. Raising & Focusing Windows

Wayland prevents background clients from stealing focus without an
activation token (`xdg_activation_v1`).

- **AT-SPI apps**: use `orca computer focus --app "<AppName>"` when the app
  appears in `orca computer list apps`.
- **Mandara launcher and dock**: `mandara msg launcher toggle` opens the
  launcher, `mandara msg dock status` lists pinned and running apps, and
  `mandara msg compositor clients` lists every window the compositor sees.
- **Cross-monitor caveat**: a window may be raised on the output where it
  already lives. Take a screenshot after focusing, query the layout with
  `mandara msg display list`, then move the pointer onto that output before
  sending keyboard shortcuts.
- **Keyboard focus**: click inside the target window before typing. Wayland
  keyboard focus follows the window that received the click, not a global
  cursor position.
