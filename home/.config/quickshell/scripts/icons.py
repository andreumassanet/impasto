#!/usr/bin/env python3

# ╭──────────────────────────────────────────────────────────────────────────╮
# │                                                                          │
# │   I C O N S                                                              │
# │   application icon themes · which are installed, where each icon is      │
# │                                                                          │
# │   github.com/andreumassanet/impasto                                      │
# │                                                                          │
# ╰──────────────────────────────────────────────────────────────────────────╯

"""Read the icon themes installed, for the shell's application icons.

  list             the themes that draw applications, as JSON, each with the
                   files of a few well-known ones
  use THEME FILE   write to FILE where THEME, and what it inherits, keeps
                   each application's icon

A theme is named by its directory. One that is not installed is replaced by
the first of FALLBACKS that is.
"""

import configparser
import hashlib
import json
import os
import sys

DATA_HOME = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
DATA_DIRS = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
ROOTS = [os.path.join(DATA_HOME, "icons"), os.path.expanduser("~/.icons"),
         *[os.path.join(path, "icons") for path in DATA_DIRS.split(":") if path]]

FALLBACKS = ("Colloid-Dark", "Colloid", "WhiteSur-dark", "Papirus-Dark", "Papirus")

# Generated for the file manager, drawn for GTK's own controls, or empty.
SKIPPED = {"impasto", "hicolor", "default", "Adwaita", "AdwaitaLegacy"}

# With fewer it is a cursor theme, or a set of symbols.
FEWEST = 200
FEWEST_SAMPLES = 4

SAMPLES = (("firefox",), ("kitty", "utilities-terminal"), ("spotify", "spotify-client"),
           ("org.gimp.GIMP", "gimp"), ("discord",), ("steam",))


def find(name):
    for root in ROOTS:
        path = os.path.join(root, name)
        if os.path.isfile(os.path.join(path, "index.theme")):
            return path
    return None


def describe(path):
    """The theme's own section, and its application folders, best first."""
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        parser.read(os.path.join(path, "index.theme"), encoding="utf-8")
        theme = parser["Icon Theme"]
    except (configparser.Error, KeyError, UnicodeDecodeError, OSError):
        return None, []
    folders = []
    listed = theme.get("Directories", "") + "," + theme.get("ScaledDirectories", "")
    for folder in dict.fromkeys(part.strip() for part in listed.split(",")):
        if not folder or folder not in parser or "symbolic" in folder:
            continue
        section = parser[folder]
        if section.get("Context", "").lower() not in ("applications", "apps"):
            continue
        try:
            size = int(section.get("Size", "0")) * int(section.get("Scale", "1"))
        except ValueError:
            continue
        folders.append((section.get("Type", "").lower() == "scalable", size, folder))
    folders.sort(reverse=True)
    return theme, [folder for _, _, folder in folders]


def icons(path, folders):
    """Every application's icon in one theme: name to file."""
    found = {}
    for folder in folders:
        try:
            names = os.listdir(os.path.join(path, folder))
        except OSError:
            continue
        for name in names:
            stem, extension = os.path.splitext(name)
            if extension in (".svg", ".png") and stem not in found:
                found[stem] = os.path.join(path, folder, name)
    return found


def resolve(name):
    """The icons of a theme with those it inherits under them."""
    found, seen, queue = {}, set(), [name]
    while queue:
        current = queue.pop(0)
        if current in seen or current == "hicolor":
            continue
        seen.add(current)
        path = find(current)
        if path is None:
            continue
        theme, folders = describe(path)
        if theme is None:
            continue
        for icon, file in icons(path, folders).items():
            found.setdefault(icon, file)
        queue += [part.strip() for part in theme.get("Inherits", "").split(",") if part.strip()]
    return found


def family(name):
    """A theme without its light or dark, and which of them it is."""
    for suffix in ("-dark", "-light", "_dark", "_light"):
        if name.lower().endswith(suffix):
            return name[:-len(suffix)], suffix[1:]
    return name, ""


def drawn(samples):
    """What tells one drawing from another: variants often differ in folders."""
    digest = hashlib.sha1()
    for sample in samples:
        with open(sample, "rb") as handle:
            digest.update(handle.read())
    return digest.digest()


def installed():
    families = {}
    for root in ROOTS:
        try:
            names = sorted(os.listdir(root))
        except OSError:
            continue
        for name in names:
            if name in SKIPPED or find(name) != os.path.join(root, name):
                continue
            base, shade = family(name)
            # The dark one of a family, for a shell that is.
            rank = {"dark": 0, "": 1, "light": 2}[shade]
            if base not in families or rank < families[base][0]:
                families[base] = (rank, name)
    themes, seen = [], set()
    for base, (_, name) in sorted(families.items(), key=lambda entry: entry[0].lower()):
        path = find(name)
        found = icons(path, describe(path)[1])
        if len(found) < FEWEST:
            continue
        samples = [next((found[icon] for icon in names
                         if icon in found and os.path.exists(found[icon])), "") for names in SAMPLES]
        samples = [sample for sample in samples if sample]
        if len(samples) < FEWEST_SAMPLES or drawn(samples) in seen:
            continue
        seen.add(drawn(samples))
        themes.append({"id": name, "label": base.replace("-", " ").replace("_", " "),
                       "samples": samples})
    return themes


def use(name, target):
    chosen = next((each for each in (name, *FALLBACKS) if find(each)), "")
    content = json.dumps({"theme": chosen, "icons": resolve(chosen) if chosen else {}})
    try:
        with open(target, encoding="utf-8") as handle:
            if handle.read() == content:
                return
    except OSError:
        pass
    os.makedirs(os.path.dirname(target), exist_ok=True)
    partial = f"{target}.{os.getpid()}"
    with open(partial, "w", encoding="utf-8") as handle:
        handle.write(content)
    os.replace(partial, target)


def main():
    if sys.argv[1:] == ["list"]:
        json.dump(installed(), sys.stdout)
    elif len(sys.argv) == 4 and sys.argv[1] == "use":
        use(sys.argv[2], sys.argv[3])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
