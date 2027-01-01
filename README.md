<p align="center">
  <img src=".github/assets/cover.webp" alt="The word impasto, large and white, over a painting of a tree beside a pond at dusk, with the bar along the top edge" width="100%">
</p>

<p align="center">
  <a href="https://trendshift.io/repositories/233611"><img src=".github/assets/cards/day.svg" alt="#1 QML repository of the day on Trendshift"></a>
  <a href="https://trendshift.io/repositories/233611"><img src=".github/assets/cards/week.svg" alt="#4 QML repository of the week on Trendshift"></a>
  <a href="https://github.com/andreumassanet/impasto/stargazers"><img src=".github/assets/cards/star.svg" alt="Star it on GitHub"></a>
  <a href="https://github.com/andreumassanet/impasto/releases/latest"><img src=".github/assets/cards/releases.svg" alt="Releases"></a>
  <a href="https://andreumassanet.github.io/impasto-docs/"><img src=".github/assets/cards/docs.svg" alt="Documentation"></a>
</p>

<h3 align="center">Pick a wallpaper. The whole desktop repaints itself.</h3>

<p align="center">
  A shell for Hyprland on Arch Linux, written in Quickshell.
</p>

<p align="center">
  <img src=".github/assets/repaint.webp" alt="The wallpaper changing four times, and the bar, the widgets, the terminal and the system monitor repainting with each one" width="100%">
</p>

<p align="center">
  The bar, the widgets, the terminal, the editors, the browser, the chat and the folders.<br>
  Thirty-four paintings come with it, and any picture of yours works too.<br>
  <b>The pictures below use sixteen of them, and nobody picked the colours.</b>
</p>

<br>

<h3 align="center">One island, every shape</h3>

<p align="center">
  The black capsule that tells the time is also the launcher, the control centre,<br>
  the calendar and everything else. It grows into what you ask for and goes back.
</p>

<p align="center">
  <img src=".github/assets/island.webp" alt="Three upright pictures of the island open: the launcher in orange over a red savanna, the control centre in teal over a bay at night, and the calendar over a tree full of oranges" width="100%">
</p>

<br>

<h3 align="center">A bar in four cuts</h3>

<p align="center">
  Grouped, spread, all in one, or a bezel along the top. Drag the pieces where you want them.
</p>

<p align="center">
  <img src=".github/assets/bar.webp" alt="Four strips of the top of the screen, each with the bar in one of its styles: grouped round a notch, spread to the edges, in a single capsule, and as a bezel" width="100%">
</p>

<br>

<h3 align="center">Widgets on the paint</h3>

<p align="center">
  Right-click the wallpaper and put anything on it. Click a widget to change it from the inside.
</p>

<p align="center">
  <img src=".github/assets/widgets.webp" alt="A desk full of widgets: a clock with digits and one with hands, the weather, a record playing, the pets, the month, the processor, the battery, the GitHub wall, tasks, notes, markets, screen time, an hourglass and the lyrics" width="100%">
</p>

<br>

<h3 align="center">Or make it glass</h3>

<p align="center">
  Tinted or liquid, chosen apart for the island, the widgets, the dock and the terminal.
</p>

<p align="center">
  <img src=".github/assets/glass.webp" alt="The control centre twice over a painting of koi: in tinted glass, and in clear liquid glass" width="100%">
</p>

<br>

<h3 align="center">And there is a lot more in there</h3>

<p align="center">
  Notes, a task board, twelve games, screen time, the weather, the markets and five pets to look after.<br>
  Your packages, servers, virtual machines and camera effects too, and none of them is a window.
</p>

<p align="center">
  <img src=".github/assets/menus.webp" alt="Eight menus of the island, each over its own painting: the wall of notes, a note open, the twelve games, the task board, the screen time, the weather, the markets and the five pets" width="100%">
</p>

<br>

<h3 align="center">It knows your face</h3>

<p align="center">
  Locked, your wallpaper is wet paint. With an infrared camera, touch a key, look up,
  and it comes back together. The password always works too.
</p>

<p align="center">
  <img src=".github/assets/lock.webp" alt="The desk locking: the wallpaper stirred into liquid paint under a large clock, a ring turning round the picture while the camera looks, and the painting coming back together as the desk" width="100%">
</p>

<br>

<h3 align="center">Installation</h3>

On Arch Linux, with Hyprland 0.56 or newer:

```bash
git clone https://github.com/andreumassanet/impasto.git ~/impasto
cd ~/impasto
./setup install
```

It installs what is missing, copies the configuration into place, and sets up
the login screen, the plugins and the programs around the shell. Your own files
are safe: whatever was in the way is moved to a backup, and a file you have
edited is never written over.

```bash
./setup update                  # bring it up to date
./setup uninstall               # remove it, and put back what it moved aside
./setup install --shell-only    # only the shell and Hyprland, no other program's configuration
./setup help                    # everything else it does
```

The [install page](https://andreumassanet.github.io/impasto-docs/start/install/) has every flag, and
[Files](https://andreumassanet.github.io/impasto-docs/reference/files/) says where your own changes go so that an update
keeps them. Something not working? [Open an issue](https://github.com/andreumassanet/impasto/issues).

<br>

<h3 align="center">Keys</h3>

Nearly everything is one key away with `Super`. The rest follow a pattern:
`Shift` is the stronger form of the same key, `Alt` sends the window there
instead of you, and `Ctrl` is for the shell and the screens. These are the ones
to start with. `Super` `H` shows all the others, and Settings changes any of them.

<div align="center">

<table>
<tr><td><code>Super</code> <code>Space</code></td><td>the launcher</td><td><code>Super</code> <code>Return</code></td><td>a terminal</td></tr>
<tr><td><code>Super</code> <code>A</code></td><td>the control centre</td><td><code>Super</code> <code>Q</code></td><td>close the window</td></tr>
<tr><td><code>Super</code> <code>Tab</code></td><td>every workspace</td><td><code>Super</code> <code>Shift</code> <code>S</code></td><td>a screenshot</td></tr>
<tr><td><code>Super</code> <code>T</code></td><td>the wallpaper and its colours</td><td><code>Super</code> <code>V</code></td><td>the clipboard</td></tr>
<tr><td><code>Super</code> <code>S</code></td><td>notes</td><td><code>Super</code> <code>X</code></td><td>lock, sleep or leave</td></tr>
<tr><td><code>Super</code> <code>,</code></td><td>Settings</td><td><code>Super</code> <code>H</code></td><td>all the others</td></tr>
</table>

</div>

<br>

<h3 align="center">Credits</h3>

The ideas of [Tide-island](https://github.com/enhaoswen/Tide-island),
[ChillPill-Shell](https://github.com/LUCKYS1NGHH/ChillPill-Shell),
[k4](https://github.com/k4ditano/k4) and
[pocket-dots](https://github.com/diegoMalagrida/pocket-dots) taught this one a
lot, and [saneAspect](https://www.youtube.com/@saneAspect) started it. No code
was copied from any of them.

Built on [Quickshell](https://quickshell.org) and [Hyprland](https://hypr.land).
The pointer is [Bibata](https://github.com/ful1e5/Bibata_Cursor) and the folders
are [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme), both
recoloured. The app icons are
[Colloid](https://github.com/vinceliuice/Colloid-icon-theme), and the type is
[Inter](https://rsms.me/inter/) and
[JetBrains Mono](https://www.jetbrains.com/lp/mono/).
[Catppuccin](https://catppuccin.com),
[Tokyo Night](https://github.com/folke/tokyonight.nvim),
[Gruvbox](https://github.com/morhetz/gruvbox), [Nord](https://www.nordtheme.com)
and [Rosé Pine](https://rosepinetheme.com) are there as their authors made them.

<br>

<a href="https://star-history.com/#andreumassanet/impasto&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=andreumassanet/impasto&type=Date&theme=dark">
    <img src="https://api.star-history.com/svg?repos=andreumassanet/impasto&type=Date" alt="Star history of impasto" width="100%">
  </picture>
</a>

<p align="center"><sub><a href="LICENSE">GPL-3.0</a> © 2026 Andreu Massanet</sub></p>
