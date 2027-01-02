#!/usr/bin/env python3

# ╭──────────────────────────────────────────────────────────────────────────╮
# │                                                                          │
# │   A P P L I C A T I O N S                                                │
# │   desktop entry index for the launcher                                   │
# │                                                                          │
# │   github.com/andreumassanet/impasto                                      │
# │                                                                          │
# ╰──────────────────────────────────────────────────────────────────────────╯

"""List the desktop entries the launcher can start.

Directories are scanned in XDG precedence order and the first entry wins, so
a user override in ~/.local/share/applications shadows the system copy.
"""

import configparser
import json
import os
import sys

XDG_DATA_HOME = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
XDG_DATA_DIRS = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"

APPLICATION_DIRS = [
    os.path.join(directory, "applications")
    for directory in [XDG_DATA_HOME, *XDG_DATA_DIRS.split(":")]
    if directory
]


def is_true(section, key):
    # Not getboolean, which raises on a value it does not know, and one bad
    # file would empty the launcher.
    return section.get(key, "").strip().lower() == "true"


def locale_keys():
    """The locale suffixes to try, most specific first.

    As the Desktop Entry spec orders them, under "Localized values for keys".
    """
    value = os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or ""
    value, _, modifier = value.partition("@")
    value = value.split(".", 1)[0]
    lang, _, country = value.partition("_")
    if not lang or lang in ("C", "POSIX"):
        return []
    keys = []
    if country and modifier:
        keys.append(f"{lang}_{country}@{modifier}")
    if country:
        keys.append(f"{lang}_{country}")
    if modifier:
        keys.append(f"{lang}@{modifier}")
    keys.append(lang)
    return keys


LOCALE_KEYS = locale_keys()


def localized(section, key, fallback=""):
    """The value of key in the user's language, or the untranslated one."""
    for suffix in LOCALE_KEYS:
        value = section.get(f"{key}[{suffix}]", "").strip()
        if value:
            return value
    return section.get(key, fallback).strip()


def read_entry(path):
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        parser.read(path, encoding="utf-8")
        section = parser["Desktop Entry"]
    except (configparser.Error, KeyError, UnicodeDecodeError, OSError):
        return None

    if section.get("Type") != "Application":
        return None
    if is_true(section, "NoDisplay") or is_true(section, "Hidden"):
        return None

    name = localized(section, "Name")
    if not name:
        return None

    # The untranslated ones stay searchable: "files" still finds Archivos.
    keywords = " ".join([localized(section, "Keywords"), section.get("Keywords", ""),
                         localized(section, "GenericName"), section.get("GenericName", "")])
    return {
        "kind": "app",
        "id": os.path.basename(path),
        "name": name,
        # What some windows are classed by, whatever the language.
        "original": section.get("Name", "").strip() or name,
        "subtitle": localized(section, "Comment") or localized(section, "GenericName", "Application"),
        "keywords": keywords,
        # The desktop entry's own icon name, resolved against the icon theme by
        # the shell. Empty is fine: the launcher falls back to a glyph.
        "icon": section.get("Icon", "").strip(),
        "exec": section.get("Exec", "").strip(),
        # The only field linking an entry to an open window, which the dock
        # uses to match running apps. Most entries omit it, so it is just
        # the first guess.
        "wmclass": section.get("StartupWMClass", "").strip(),
        # Freedesktop categories, which screen time groups by.
        "categories": [part for part in section.get("Categories", "").split(";") if part],
    }


def list_applications():
    applications = []
    # Names, listed or not: a copy that only hides an application hides the
    # one it shadows too.
    seen = set()
    for directory in APPLICATION_DIRS:
        if not os.path.isdir(directory):
            continue
        try:
            entries = os.listdir(directory)
        except OSError as error:
            sys.stderr.write(f"Cannot read {directory}: {error}\n")
            continue
        for entry in entries:
            if not entry.endswith(".desktop") or entry in seen:
                continue
            seen.add(entry)
            application = read_entry(os.path.join(directory, entry))
            if application:
                applications.append(application)
    return sorted(applications, key=lambda app: app["name"].lower())


if __name__ == "__main__":
    print(json.dumps(list_applications()))
