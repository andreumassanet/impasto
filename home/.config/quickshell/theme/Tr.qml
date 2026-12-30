// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   T R                                                                    │
// │   singleton · what language the shell speaks                             │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../services"

// Translations, keyed by the English source string, so a missing
// translation falls back to English rather than to an id. `t` reads `table`,
// so bindings through it update when the setting changes.
//
// A language is a file, `lang/<id>.json`, and a row here. The id is a locale's,
// which the dates are written with.
QtObject {
    id: root

    readonly property string language: SettingsService.language

    readonly property var languages: [
        { id: "en", label: "English" },
        { id: "es", label: "Español" },
        { id: "ca", label: "Català" },
        { id: "fr", label: "Français" },
        { id: "de", label: "Deutsch" },
        { id: "it", label: "Italiano" },
        { id: "pt", label: "Português" },
        { id: "ru", label: "Русский" },
        { id: "zh", label: "简体中文" },
        { id: "ja", label: "日本語" }
    ]

    function t(text: string): string {
        return root.table[text] || text
    }

    // One English word that two rooms say differently: the key is
    // "room|text", and a language without that entry takes `t`'s.
    function tIn(room: string, text: string): string {
        return root.table[`${room}|${text}`] || root.t(text)
    }

    // A date in the shell's language. Qt's own formatting spells day and
    // month names in English whatever the locale, so English keeps it. A month
    // that opens the date is a heading: standing alone, which some languages
    // decline apart, and with a capital. Chinese and Japanese write the date
    // from the year down.
    function date(when: var, format: string): string {
        if (root.language === "en")
            return Qt.formatDateTime(when, format)
        const locale = Qt.locale(root.language)
        if (root.language === "zh" || root.language === "ja")
            return locale.toString(when, root.downward[format] ?? format)
        if (root.language === "es" || root.language === "pt")
            format = format.replace("d MMMM", "d 'de' MMMM")
        else if (root.language === "de")
            format = format.replace(/\bd M/, "d. M")
        if (format.startsWith("MMMM")) {
            const month = locale.standaloneMonthName(when.getMonth(), Locale.LongFormat)
            return month.charAt(0).toUpperCase() + month.slice(1)
                + locale.toString(when, format.slice(4))
        }
        return locale.toString(when, format)
    }

    readonly property var downward: ({
        "d MMM": "M月d日",
        "d MMMM": "M月d日",
        "d MMM · HH:mm": "M月d日 · HH:mm",
        "d MMM yyyy": "yyyy年M月d日",
        "ddd d": "d日 ddd",
        "ddd d MMM": "M月d日 ddd",
        "dddd d": "d日 dddd",
        "dddd d MMMM": "M月d日 dddd",
        "dddd, d MMMM": "M月d日 dddd",
        "MMMM yyyy": "yyyy年M月"
    })

    // A weekday's initial: one key for the week, since in English two
    // initials repeat and in Spanish Wednesday is X.
    function initial(when: var): string {
        return root.t("M T W T F S S").split(" ")[(when.getDay() + 6) % 7]
    }

    // The table of the language in use, and only that one. Read before the
    // first frame, so nothing is drawn in English and then changed.
    readonly property var table: {
        if (root.language === "en")
            return ({})
        try {
            return JSON.parse(root.file.text())
        } catch (error) {
            console.warn("Cannot read the translation:", root.language, error)
            return ({})
        }
    }

    readonly property FileView file: FileView {
        path: root.language === "en" ? "" : Quickshell.shellPath(`theme/lang/${root.language}.json`)
        blockLoading: true
        printErrors: false
    }
}
