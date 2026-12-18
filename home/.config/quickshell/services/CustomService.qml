// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C U S T O M   S E R V I C E                                            │
// │   what the user's own modules register · panels, widgets, blocks, bar    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma Singleton

import QtQuick
import Quickshell

import "../theme"

// The island's panels, the desktop's widgets, the control centre's blocks and
// the bar's modules are fixed lists in the services that own them. A module the
// user adds lives in its own folder, ~/.config/quickshell/custom/<module>/,
// which `setup` never installs into, so an update leaves it alone. Each
// folder's Main.qml is loaded at boot (shell.qml) and registers what the module
// gives, once per piece:
//
//     Component.onCompleted: {
//         CustomService.panel("mine", minePanel, { width: 420, height: 300 })
//         CustomService.widget("mine", { name: "Mine", families: ["2x2"], component: mineWidget })
//         CustomService.block("mine", { name: "Mine", icon: "󰋋", sizes: ["2x1"], component: mineBlock })
//         CustomService.module("mine", { name: "Mine", component: mineModule, width: 380, height: 200 })
//     }
//
// The services that own the lists consult these as a fallback after their own
// rows, so a registered piece is offered and drawn like a built-in one. Each
// registry is replaced on every change, so the bindings on it re-evaluate.
//
// A module needs no cleanup code: each registration is owned by the folder its
// component was loaded from (`Component.url`), and shell.qml calls `dropOwner`
// when the folder goes. An id a built-in or another module already has is
// refused with one warning, so a clash never shows twice.
Singleton {
    id: root

    // The custom/ folder as a component's `url` names it, set by shell.qml;
    // what tells which module a component came from.
    property string folder: ""

    // name → { component, size }
    property var panels: ({})

    // id → { name, families, component }; the component draws the desktop face
    // in every theme.
    property var widgets: ({})

    // id → { name, icon, sizes, component }
    property var blocks: ({})

    // id → { name, component, width, height, ring, glyph, value, available,
    // desk }; the same contract as a built-in bar module.
    property var modules: ({})

    readonly property var panelNames: Object.keys(root.panels)

    // The rows the owning services concatenate to their catalogues.
    readonly property var widgetRows: Object.keys(root.widgets)
        .map(id => ({ id: id, name: root.widgets[id].name }))

    readonly property var blockRows: Object.keys(root.blocks)
        .map(id => ({ id: id, name: root.blocks[id].name, icon: root.blocks[id].icon,
                      sizes: root.blocks[id].sizes }))

    readonly property var moduleRows: Object.keys(root.modules).map(id => {
        const module = root.modules[id]
        return { id: id, name: module.name, bar: true, desk: module.desk ?? true,
                 width: module.width ?? Theme.cardWidth, height: module.height ?? Theme.cardHeight(2, 0) }
    })

    // The modules that fill from empty to full (`ring: true`).
    readonly property var ringedModuleIds: Object.keys(root.modules)
        .filter(id => root.modules[id].ring === true)

    function panel(name: string, component: Component, size: var): void {
        if (root.claim("panel", root.panels, name, component, []))
            root.panels = root.added(root.panels, name, { component: component, size: size })
    }

    function widget(id: string, spec: var): void {
        if (root.claim("widget", root.widgets, id, spec.component, ModuleService.builtIn.map(item => item.id)))
            root.widgets = root.added(root.widgets, id, spec)
    }

    function block(id: string, spec: var): void {
        if (root.claim("block", root.blocks, id, spec.component, ControlsService.builtIn.map(item => item.id)))
            root.blocks = root.added(root.blocks, id, spec)
    }

    function module(id: string, spec: var): void {
        if (root.claim("module", root.modules, id, spec.component, ModuleService.builtIn.map(item => item.id)))
            root.modules = root.added(root.modules, id, spec)
    }

    function unregisterPanel(name: string): void {
        root.panels = root.removed(root.panels, name)
    }

    function unregisterWidget(id: string): void {
        root.widgets = root.removed(root.widgets, id)
    }

    function unregisterBlock(id: string): void {
        root.blocks = root.removed(root.blocks, id)
    }

    function unregisterModule(id: string): void {
        root.modules = root.removed(root.modules, id)
    }

    // The name of the module folder `component` was loaded from, or "" when
    // it came from elsewhere.
    // shortcut: a component defined outside its module's folder has no owner,
    // so `dropOwner` never takes it back and two such registrations count as
    // one module (no duplicate warning); give it an owner argument if a module
    // ever shares components.
    function ownerOf(component: var): string {
        const url = String(component?.url ?? "")
        if (root.folder === "" || !url.startsWith(`${root.folder}/`))
            return ""
        return url.slice(root.folder.length + 1).split("/")[0]
    }

    // A built-in id or one another module holds is not taken; the same module
    // registering again replaces its own. Panels are checked against other
    // modules only: the built-in panel names live in DynamicIsland and Commands.
    function claim(kind: string, registry: var, id: string, component: var, builtInIds: var): bool {
        const holder = builtInIds.indexOf(id) >= 0 ? "a built-in"
            : registry[id] && root.ownerOf(registry[id].component) !== root.ownerOf(component) ? "another module"
            : ""
        if (holder === "")
            return true
        console.warn(`custom ${kind} "${id}" ignored: the id already belongs to ${holder}`)
        return false
    }

    // Takes back everything the folder `owner` registered, when it goes.
    function dropOwner(owner: string): void {
        const keep = registry => {
            const kept = {}
            for (const id of Object.keys(registry)) {
                if (root.ownerOf(registry[id].component) !== owner)
                    kept[id] = registry[id]
            }
            return kept
        }
        root.panels = keep(root.panels)
        root.widgets = keep(root.widgets)
        root.blocks = keep(root.blocks)
        root.modules = keep(root.modules)
    }

    function added(registry: var, key: string, value: var): var {
        return Object.assign({}, registry, { [key]: value })
    }

    function removed(registry: var, key: string): var {
        const next = Object.assign({}, registry)
        delete next[key]
        return next
    }
}
