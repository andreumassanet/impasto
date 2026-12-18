<p align="center">
  <img src=".github/assets/banner.jpg" alt="impasto — the island, become the mark, over a painting of Mount Fuji" width="100%">
</p>

<p align="center">
  <b>A Hyprland shell whose colours come from a painting.</b><br>
  One black island that changes shape, a desk of widgets under the windows,<br>
  and every program around it repainted by whatever wallpaper is up.
</p>

<p align="center">
  <a href="https://github.com/andreumassanet/impasto/actions/workflows/check.yml"><img src="https://github.com/andreumassanet/impasto/actions/workflows/check.yml/badge.svg" alt="check"></a>
  <img src="https://img.shields.io/badge/Arch_Linux-1793d1?style=flat-square&logo=archlinux&logoColor=white" alt="Arch Linux">
  <img src="https://img.shields.io/badge/Hyprland-Lua_config-58e1ff?style=flat-square&logo=hyprland&logoColor=white" alt="Hyprland">
  <img src="https://img.shields.io/badge/Quickshell-0.3-000000?style=flat-square" alt="Quickshell">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-2e509e?style=flat-square" alt="GPL-3.0"></a>
</p>

<p align="center">
  <a href="https://trendshift.io/repositories/233611"><img src="https://trendshift.io/api/badge/trendshift/repositories/233611/daily?language=QML" alt="#1 QML repository of the day on Trendshift" width="250" height="55"></a>
  <a href="https://trendshift.io/repositories/233611"><img src="https://trendshift.io/api/badge/trendshift/repositories/233611/weekly?language=QML" alt="#4 QML repository of the week on Trendshift" width="250" height="55"></a>
</p>

<p align="center">
  <a href="https://andreumassanet.github.io/impasto-docs/"><b>Documentation</b></a> ·
  <a href="#the-island">The island</a> ·
  <a href="#the-bar">The bar</a> ·
  <a href="#the-desktop">The desktop</a> ·
  <a href="#liquid-glass">Liquid glass</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#keys">Keys</a>
</p>

<p align="center">
  <img src=".github/assets/hero.jpg" alt="The desk: the island with a track playing, widgets down the right, a note deck on the left edge, a terminal with the lava lamp greeting, and the dock" width="100%">
</p>

The name is the technique the wallpapers are painted in: paint laid on thick
enough to keep the mark of the brush. It is a shell first and a dotfiles
repository second — `home/.config/quickshell` is most of the code, and the rest
of `home/` is the desk around it: the terminal, the prompt, two editors, two
file managers, a browser, a chat client, the login screen. **Change the
wallpaper and all of it follows.**

## The island

<p align="center">
  <img src=".github/assets/island.gif" alt="The island at rest, opening a glance under the pointer, becoming the control centre, then the launcher doing a sum and listing the shell's places, then a notification arriving" width="100%">
</p>

**The island is one object that changes shape.** A black capsule in the middle
of the bar rests on the time and turns into everything else: the glance under
the pointer, the control centre, the launcher, the overview, a notification, a
game — each the size of what is in it, with no title and no close button. What
is running sits either side of the time — a countdown, the track, or whatever
is using the microphone, the camera or the screen — and every module on the bar
opens into the island rather than into a popup of its own. A notification
arrives there with its buttons, and stays in the control centre's list.

<p align="center">
  <img src=".github/assets/island-details.jpg" alt="Module details in the island: the player, the battery, Claude Code's usage, the processor and memory, the volume, the Wi-Fi list, the weather, the pet, the month with task dots, the tasks, a countdown and the GitHub wall" width="100%">
</p>

## The bar

<p align="center">
  <img src=".github/assets/bar-styles.jpg" alt="The same bar in its three styles: grouped round the island, spread to the two edges, and everything inside one capsule" width="100%">
</p>

**Four styles, one layout.** Pieces are dragged out of a catalogue onto a
picture of the bar, then drawn grouped round the island, spread to the edges,
all inside one capsule, or on a bezel across the top edge that the island
drops out of. The screen's corners can be rounded to match. A module tells you something and opens its detail; a
button opens something — any panel the control centre does, the capture
surface, or Settings. Each shows its symbol or its ring, with its figure
always, never or under the pointer — two settings for the whole bar, and any
piece can have a look of its own. The sides sit in capsules or straight on the
wallpaper, the workspace strip is dots, bars, rings or numbers written out, and
a tray holds the icons applications put there.

**On more than one screen, every screen gets the whole bar**, and the island is
live on the one you are typing on. Each screen keeps widgets and notes of its
own and the dock is on all of them, a workspace number brings that workspace to
the screen you are on, and the brightness keys dim that screen — an external
monitor over DDC/CI.

## The desktop

<p align="center">
  <img src=".github/assets/repaint.gif" alt="The wallpaper changing three times, and the bar, the widgets, the terminal and the system monitor repainting with each one" width="100%">
</p>

**The palette comes out of the painting.** Pick a wallpaper and its colours
reach everything at once: the island and the widgets, the terminal, neovim,
VSCodium, the GTK and Qt windows, Nautilus down to its folders, Vesktop, Zen
and Spotify. Thirty-three paintings come with it, and a video can be the wallpaper
too.

**Any module can live on the wallpaper**, on a grid, in four shapes, drawn in
one of three themes: *Modern*, *Analogue* or *Sticker*. Right-click the
wallpaper to arrange it.

## Liquid glass

<p align="center">
  <img src=".github/assets/liquid-glass.jpg" alt="The control centre three times over a painting of a rocket launch: solid black, tinted glass over the blur, and clear liquid glass lit from one side" width="100%">
</p>

**Every layer picks its material**: the island and the bar, the dock, the
widgets and the terminal, each classic, glass or liquid. The windows can bend
the painting at their edges too.

## Everything else, in the island

<p align="center">
  <img src=".github/assets/panels.jpg" alt="Six panels of the island: notes in handwriting on pastel paper, Tetris, the task board with three lanes, a day of screen time by app, the virtual machine catalogue, and the local servers listening with their ports" width="100%">
</p>

**Every tool is a panel of the island**, not a window: notes, tasks, eleven
games, screen time, virtual machines, the servers you have running, your
packages and effects for the webcam in any call. A pet lives on the bar, and
<kbd>SUPER</kbd> <kbd>H</kbd> lists the key for each.

### Custom modules

A module of your own is a folder in `~/.config/quickshell/custom/`, which the
installer never writes to, so an update leaves it alone. Each folder is loaded
on its own at boot: one with an error is the only one that fails.

```
~/.config/quickshell/custom/
└── mine/
    ├── Main.qml        # registers what the module gives
    └── MyPanel.qml     # anything else it needs, loaded from Main.qml
```

`Main.qml` registers its pieces with `CustomService`. A module can give any of
the four, each from one call. Imports from inside a module are one level
deeper than the shell's own: `"../../services"`, `"../../theme"`,
`"../../components"`. Shell types that are not in those folders, such as
`DetailHeading`, come from `import "../.."`; `"../../bar/island"` does not
provide them.

An island **panel**, opened by `qs ipc call panel open mine` or a key bound to
that command. It may declare `signal back()` to return to the control centre:

```qml
import QtQuick
import "../../services"

Item {
    Component { id: minePanel; MyPanel {} }

    Component.onCompleted: CustomService.panel("mine", minePanel, { width: 420, height: 300 })
}
```

A desktop **widget**, offered in the desktop's tray and drawn in every theme.
`families` are the sizes it has a face for, smallest first. The component may
declare `family`, `ink` (the widget's colours) and `row` to receive them:

```qml
Component { id: mineWidget; MyWidget {} }

Component.onCompleted: CustomService.widget("mine", {
    name: "Mine", families: ["2x2", "4x2"], component: mineWidget })
```

A control-centre **block**, offered in its tray. `sizes` are columns by rows,
smallest first. The component may declare `blockId`, `size` and `shape`
(`{ cols, rows }`) to receive them, and `signal panelRequested(string panel)`
to open a panel:

```qml
Component { id: mineBlock; MyBlock {} }

Component.onCompleted: CustomService.block("mine", {
    name: "Mine", icon: "󰋋", sizes: ["2x1", "2x2"], component: mineBlock })
```

A bar **module**, the same as the built-in ones: it appears in Settings › Bar
layout, takes every chip shape and figure, shows its component as the detail
under the island at `width` × `height`, and as a widget on the desktop (unless
`desk: false`). `ring: true` gives it a ring chip, drawn by the component with
`compact: true`, which it declares to receive it. `glyph` and `value` are
functions returning the chip's symbol and figure, `available` one returning
whether the module shows at all:

```qml
Component { id: mineModule; MyModule {} }  // declares `property bool compact`

Component.onCompleted: CustomService.module("mine", {
    name: "Mine", component: mineModule, width: 380, height: 200,
    ring: false, glyph: () => "󰋋", value: () => "80%", available: () => true })
```

Every kind has an `unregister` twin (`CustomService.unregisterPanel(name)`,
`unregisterWidget(id)`, `unregisterBlock(id)`, `unregisterModule(id)`). A module
can use the island's own components and the live theme.

A component sees its declared defaults in its own `Component.onCompleted` and
receives the injected properties (`compact`, `family`, `size`...) right after,
so bind to them instead of reading them once. Removing a module's folder takes
its pieces back, and an id a built-in or another module already has is refused
with one warning in the log.

#### Todo: no-code customisation

- Create widgets and bar elements from Settings, without writing QML.
- A manifest file per module, instead of registering from `Main.qml`.
- Enable and disable a module from Settings.

## Lock and login

<p align="center">
  <img src=".github/assets/lock.gif" alt="The lock screen over the blurred cover of the track playing, the lyrics moving line by line beside the cover, then a touch: a ring turns round the padlock, closes green, and the blur lifts off the desk" width="100%">
</p>

**The lock shows what is playing**: the cover blurred behind it and the
lyrics in time. **With an infrared camera it opens for your face.** The login
screen and the boot splash are the same design, before there is a session.

## Installation

Arch Linux and Hyprland 0.56 or newer, from a terminal or a console:

```bash
git clone https://github.com/andreumassanet/impasto.git ~/impasto
cd ~/impasto
./setup install
```

It installs what is missing, copies `home/` and `system/` into place, and sets
up the login screen, the plugins and the programs around the shell. Run
`./setup` alone to pick from a menu instead.

<details>
<summary><b>Flags</b></summary>
<br>

| Flag | |
|---|---|
| `--skip-packages` | install nothing; copy and build only |
| `--skip-system` | leave `/` alone — no login screen, no printing, and no password for it |
| `--skip-plugins` | no shake to find, no glass |
| `--skip-extras` | leave Nautilus, VSCodium, Vesktop, Spotify, GTK, face unlock, the camera and the boot splash alone |
| `--shell-only` | only the shell and Hyprland: `~/.config/quickshell`, `~/.config/hypr` (never its `custom/` folder), the shell's data, the wallpapers and the `impasto` command. The packages are the full list, and `--skip-packages` installs none. No `/`, no plugins, no extras, no other program's config, and the palette is written to none of the other programs until you choose some in Settings › Appearance. Remembered, so `update` and `sync` keep to it, and `./setup report` says what it left out |
| `--full` | everything again, and forget `--shell-only` |
| `--aur-helper yay\|paru` | which helper builds the AUR half — built from the AUR if you have neither |
| `--noconfirm` | take the default at every question |
| `-n`, `--dry-run` | say what would happen, and do none of it |

</details>

```bash
./setup update       # git pull, then install again — the same flags
./setup uninstall    # remove what it installed, and put back what it moved aside
./setup help         # every verb and flag
```

Nothing is linked: `setup` copies, keeps a backup of anything in the way, and
never overwrites a file you edited.

<details>
<summary><b>Your own Hyprland changes</b></summary>
<br>

A file in `~/.config/hypr/custom/` named like a module in
`~/.config/hypr/modules/` is loaded right after it, so it can change what the
module set, and `setup update` never touches it. A file that is not there is
skipped.

```lua
-- ~/.config/hypr/custom/keybinds.lua
hl.bind("SUPER + D", hl.dsp.exec_cmd("drawio"), { description = "App: draw.io" })
```

The modules are `monitors`, `autostart`, `env`, `look`, `animations`,
`input`, `keybinds` and `windowrules`. To change an existing key, use
Settings → Keys instead.

</details>

<details>
<summary><b>Components</b></summary>
<br>

| | | |
|---|---|---|
| 🪟 | Compositor | [Hyprland](https://hypr.land) |
| 🖱️ | Shake to find | [hypr-dynamic-cursors](https://github.com/VirtCode/hypr-dynamic-cursors) |
| 🫧 | Glass on the windows | [hyprglass](https://github.com/hyprnux/hyprglass) |
| 🐚 | Desktop shell | [Quickshell](https://quickshell.org) |
| 🖼️ | Wallpaper daemon | [awww](https://github.com/LGFae/swww) |
| 🖥️ | Terminal | [kitty](https://sw.kovidgoyal.net/kitty/) |
| ⌨️ | Interactive shell | [zsh](https://www.zsh.org) · [oh-my-zsh](https://ohmyz.sh) |
| ❯ | Prompt | [starship](https://starship.rs) |
| 🎨 | Greeting | [fastfetch](https://github.com/fastfetch-cli/fastfetch) |
| 📊 | System monitor | [btop](https://github.com/aristocratos/btop) |
| 🎵 | Audio visualiser | [cava](https://github.com/karlstav/cava) |
| 📁 | File manager | [yazi](https://yazi-rs.github.io) |
| 🗂️ | File manager in a window | [Nautilus](https://apps.gnome.org/Nautilus/) |
| ✏️ | Editor | [neovim](https://neovim.io) |
| 📝 | Editor in a window | [VSCodium](https://vscodium.com) |
| 🖼️ | Image viewer | [imv](https://sr.ht/~exec64/imv/) |
| 🪄 | Annotator | [satty](https://github.com/gabm/Satty) |
| 💬 | Chat | [Vesktop](https://github.com/Vencord/Vesktop) |
| 🎧 | Player | [Spotify](https://www.spotify.com) · [spicetify](https://spicetify.app) |
| 🌐 | Browser | [Zen](https://zen-browser.app) |
| 🔆 | Monitor brightness | [ddcutil](https://www.ddcutil.com) |
| 🖨️ | Printing | [CUPS](https://openprinting.github.io/cups/) · [Avahi](https://avahi.org) |
| 🔑 | Login screen | [SDDM](https://github.com/sddm/sddm) |
| 🎨 | Boot splash | [Plymouth](https://gitlab.freedesktop.org/plymouth/plymouth) |
| 👤 | Face unlock | [howdy-next](https://codeberg.org/nathawat/howdy-next) |
| 📷 | Camera effects | [MediaPipe](https://ai.google.dev/edge/mediapipe) · [v4l2loopback](https://github.com/umlaeute/v4l2loopback) |

</details>

## Keys

Every key belongs to a profile: Settings → Keys changes any of them, the
compositor's included, and switching profile switches them all. A few worth
knowing first:

- <kbd>SUPER</kbd> <kbd>Return</kbd> a terminal, <kbd>SUPER</kbd> <kbd>Space</kbd>
  the launcher, <kbd>SUPER</kbd> <kbd>Q</kbd> closes the window
- <kbd>SUPER</kbd> <kbd>1</kbd>…<kbd>0</kbd> a workspace, on the screen you are
  on, <kbd>SUPER</kbd> <kbd>TAB</kbd> all of them at once
- <kbd>SUPER</kbd> <kbd>CTRL</kbd> <kbd>←</kbd> <kbd>→</kbd> the other screen
- <kbd>SUPER</kbd> <kbd>X</kbd> the session menu, <kbd>SUPER</kbd> <kbd>L</kbd>
  locks
- <kbd>SUPER</kbd> <kbd>H</kbd> every other key, on the island

Each modifier adds one meaning, so a key you have not learnt can be guessed
from one you have:

| Modifier | Means | For example |
|---|---|---|
| <kbd>SUPER</kbd> | open, go to, or act on the focused window | <kbd>T</kbd> appearance, <kbd>F</kbd> full screen, <kbd>1</kbd> workspace 1 |
| <kbd>SHIFT</kbd> | the stronger or second form of the same key | <kbd>Q</kbd> closes, <kbd>SHIFT</kbd> <kbd>Q</kbd> kills; <kbd>SHIFT</kbd> <kbd>F</kbd> maximises; <kbd>SHIFT</kbd> <kbd>Space</kbd> floats |
| <kbd>ALT</kbd> | the window goes there instead of you | <kbd>ALT</kbd> <kbd>1</kbd> sends it to workspace 1, <kbd>ALT</kbd> <kbd>←</kbd> <kbd>→</kbd> to the next screen |
| <kbd>CTRL</kbd> | the shell and the screens rather than a window | <kbd>CTRL</kbd> <kbd>B</kbd> the bar, <kbd>CTRL</kbd> <kbd>R</kbd> restarts the shell, <kbd>CTRL</kbd> <kbd>←</kbd> <kbd>→</kbd> focuses a screen |

They combine: <kbd>SUPER</kbd> <kbd>ALT</kbd> <kbd>SHIFT</kbd> <kbd>←</kbd>
<kbd>→</kbd> takes the whole workspace to the next screen. <kbd>ALT</kbd>
<kbd>Tab</kbd> and the media keys keep the meaning they have everywhere else.

## Credits

These are worth your time whether or not you use this repository. No code was
copied from any of them; what carried over from the shells are ideas — one file
per island state, one transient signal for every ephemeral event, and input
debounced to one frame.

- [pocket-dots](https://github.com/diegoMalagrida/pocket-dots) — a notch on
  the top edge that every panel unfolds out of, coloured by the wallpaper
- [saneAspect](https://www.youtube.com/@saneAspect) — the Hyprland setups on
  YouTube that started all this
- [Tide-island](https://github.com/enhaoswen/Tide-island) — the closest thing to
  a complete dynamic island for Hyprland
- [ChillPill-Shell](https://github.com/LUCKYS1NGHH/ChillPill-Shell) — a dynamic
  pill bar built to stay light without a dedicated GPU
- [k4](https://github.com/k4ditano/k4) — a dynamic island bar with a documented
  plugin API

Built on [Quickshell](https://quickshell.org) and [Hyprland](https://hypr.land).
The pointer is [Bibata](https://github.com/ful1e5/Bibata_Cursor), repainted;
the folders are [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme),
re-pointed; the type is [Inter](https://rsms.me/inter/) and
[JetBrains Mono](https://www.jetbrains.com/lp/mono/). Six of the nine palettes
are other people's work, carried as they are:
[Catppuccin](https://catppuccin.com) Mocha and Latte,
[Tokyo Night](https://github.com/folke/tokyonight.nvim),
[Gruvbox](https://github.com/morhetz/gruvbox), [Nord](https://www.nordtheme.com)
and [Rosé Pine](https://rosepinetheme.com).

## Star history

<a href="https://star-history.com/#andreumassanet/impasto&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=andreumassanet/impasto&type=Date&theme=dark">
    <img src="https://api.star-history.com/svg?repos=andreumassanet/impasto&type=Date" alt="Star history of impasto" width="100%">
  </picture>
</a>

## License

Copyright © 2026 Andreu Massanet — released under the [GNU GPL-3.0](LICENSE).

You may use, study, change and share any of it. If you build on it and pass the
result on, it stays under the GPL and its source stays available. Keep the
header at the top of each file, which carries this repository's address, and a
line of credit back here is the kind thing to do.
