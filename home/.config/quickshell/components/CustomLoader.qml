// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C U S T O M   L O A D E R                                              │
// │   draws a component the user registered · hands it what it declares      │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

// A built-in face is built with its inputs written in (`compact: root.compact`);
// a component from `CustomService` is built by the user, so it cannot be. It
// declares the properties it wants (`property bool compact`) and this loader
// writes them, again whenever one changes. `inputs` names more than a given
// component declares: the others are left out.
Loader {
    id: root

    property var inputs: ({})

    function apply(): void {
        if (!root.item)
            return
        for (const name in root.inputs) {
            if (name in root.item)
                root.item[name] = root.inputs[name]
        }
    }

    onItemChanged: root.apply()
    onInputsChanged: root.apply()
}
