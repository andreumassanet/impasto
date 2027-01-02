// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S E T T I N G S   I N D E X                                            │
// │   every setting's name and where it lives, for the search                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick

import "../services"

// Every setting by its name in English, page by page and part by part, for the
// search to list and scroll to. A name is what the row, the tiles or the group
// calls itself (`label`, `subject` or `title`).
QtObject {
    id: root

    readonly property var pages: [
        { section: "bar", tab: "style", names: [
            "Style", "Sides", "Hide until pointed at", "Look", "Ground", "Shadow", "Bar height",
            "Top margin", "Side margin", "Rounded screen corners", "On every screen"] },
        { section: "bar", tab: "layout", names: [
            "Every piece", "Shape", "Figure", "Where it opens"] },
        { section: "bar", tab: "workspaces", names: [
            "Workspaces", "Applications in the current one", "Workspaces shown",
            "Workspaces available", "Numbers while Super is held", "With more screens",
            "Workspace numbers"] },
        { section: "island", tab: "island", names: [
            "Position", "A glance on hover", "Sound bars while music plays",
            "Clock", "Clock format", "Show the date", "Show seconds", "Beside the time"] },
        { section: "island", tab: "notifications", names: [
            "Time on screen", "Do not disturb", "Hold them while you share or watch", "Volume and brightness", "Other changes",
            "Per application"] },
        { section: "controls", tab: "", names: [
            "Edit control centre", "Volume above 100 %"] },
        { section: "launcher", tab: "results", names: [
            "Order", "Results shown", "Shrink to the results", "Open with Super alone",
            "Web search address"] },
        { section: "launcher", tab: "clipboard", names: [
            "Keep a history", "Entries kept", "Keep images", "Empty it on lock"] },
        { section: "dock", tab: "", names: [
            "Show the dock", "Edge", "Alignment", "Hide until pointed at",
            "Stay out on an empty workspace", "Kept on it", "Add an application", "Look",
            "Icon size", "Ground", "Opacity", "Shadow", "Launcher button", "Open applications",
            "Magnify on hover", "On every screen"] },
        { section: "widgets", tab: "", names: [
            "Arrange the desktop", "Look", "Ground", "Opacity", "Shadow",
            "Hide the notes on the edges", "Hide the spectrum"] },
        { section: "modules", tab: "", names: [
            "Weather", "Location", "Units", "Calendar", "GitHub username", "Markets",
            "Look up lyrics", "Claude folder", "Codex folder", "Pet", "Media cover", "Notes in handwriting",
            "Capture file names"] },
        { section: "appearance", tab: "wallpaper", names: [
            "Theme and wallpaper", "Transition", "Programs that follow the palette"] },
        { section: "appearance", tab: "terminal", names: [
            "Ground", "Greeting", "Greet when a terminal opens"] },
        { section: "appearance", tab: "icons", names: [
            "Application icons"] },
        { section: "appearance", tab: "type", names: [
            "Interface", "Monospace"] },
        { section: "appearance", tab: "motion", names: [
            "Game mode", "Pace"] },
        { section: "windows", tab: "", names: [
            "Layout", "Window rounding", "Inner gap", "Outer gap", "Border width", "Look",
            "Blur", "Shadow", "Inactive opacity", "Refraction", "Animation"] },
        { section: "scratchpads", tab: "", names: ["A new scratchpad"] },
        { section: "monitors", tab: "", names: [
            "On", "Scale", "Rotation", "Resolution", "Refresh rate", "Variable refresh",
            "Every screen", "Arrangement", "The main screen", "Dim below the backlight",
            "When the lid closes"] },
        { section: "input", tab: "", names: [
            "Keyboard", "Layouts, in order", "Switch between them", "Key repeat rate",
            "On-screen keyboard", "Pointer", "Sensitivity", "Cursor colour", "Cursor size",
            "Shake to find"] },
        { section: "session", tab: "lock", names: [
            "Background", "Blur", "Clock", "Music", "Its cover as the background",
            "You", "Picture", "Name"] },
        { section: "session", tab: "face", names: ["Face unlock"] },
        { section: "session", tab: "idle", names: [
            "Lock after", "Screen off after", "Suspend after", "Other times on battery"] },
        { section: "system", tab: "profiles", names: ["Reset this profile"] },
        { section: "system", tab: "machine", names: [
            "Language", "Version", "Processor", "Memory", "Uptime"] },
        { section: "system", tab: "updates", names: ["Files you changed"] }
    ]

    // The compositor's keys, less the shell's own and the scratchpads', which
    // are set on pages of their own. Descriptions are "Category · Action"; one
    // from a user's own file may be neither.
    readonly property var binds: ShortcutService.table
        .filter(row => !row.description.startsWith("Workspaces · Scratchpad ")
            && !ShortcutService.catalogue.some(entry => entry.description === row.description))
        .map(row => {
            const split = row.description.indexOf(" · ")
            return { description: row.description, combination: row.combination,
                     category: split < 0 ? "Other" : row.description.slice(0, split),
                     action: split < 0 ? row.description : row.description.slice(split + 3) }
        })

    // The rows made from a list, or there only while there is something.
    readonly property var made: [
        { section: "bar", tab: "layout",
          names: TrayService.all.length > 0 ? ["Tray"] : [] },
        { section: "island", tab: "island",
          names: ["Microphone, camera and screen in use", "Workspace", "Virtual machines",
                  "Timer", "Media"] },
        { section: "launcher", tab: "sigils",
          names: LauncherService.modes.filter(mode => mode.id !== "apps").map(mode => mode.label) },
        { section: "appearance", tab: "wallpaper",
          names: ["kitty", "Terminal greeting", "btop", "cava", "yazi", "Neovim", "imv", "GTK",
                  "Qt and KDE", "Vesktop", "Spotify", "VSCodium", "Zen", "Nautilus"] },
        { section: "scratchpads", tab: "",
          names: (SettingsService.overviewScratchpads ?? []).length > 0
              ? ["Name", "Icon", "Key", "Command", "Workspace name"] : [] },
        { section: "monitors", tab: "",
          names: MonitorService.arranged ? ["Forget this arrangement"] : [] },
        { section: "session", tab: "face",
          names: FaceService.faces.length > 0 ? ["Test it"] : [] },
        { section: "system", tab: "updates",
          names: VersionService.behind > 0 ? ["Update"] : [] },
        { section: "keys", tab: "shell",
          names: ShortcutService.catalogue.map(entry => entry.label) },
        { section: "keys", tab: "compositor",
          names: root.binds.map(row => row.action) }
    ]

    readonly property var entries: root.pages.concat(root.made).reduce((all, page) =>
        all.concat(page.names.map(name => ({ section: page.section, tab: page.tab, name: name }))), [])
}
