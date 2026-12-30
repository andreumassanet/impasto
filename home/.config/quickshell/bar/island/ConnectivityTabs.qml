// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C O N N E C T I V I T Y   T A B S                                      │
// │   bluetooth, wi-fi and sound as tabs of one panel                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../theme"
import "../../components"

// The strip in the header (`DetailHeading`) of the Wi-Fi and Bluetooth pages,
// the shell's own segmented control. Picking another asks the island
// for that panel, so every tab keeps its own size. Tab and Shift+Tab step
// through them from the page's own key handler (`handle`).
SegmentedControl {
    id: root

    // "wifi" or "bluetooth": the island panel this strip is on.
    required property string page

    signal pageRequested(string panel)

    readonly property var pages: ["wifi", "bluetooth"]

    Layout.fillWidth: true
    stretch: true
    onCard: false
    implicitHeight: Theme.controlHeight
    labelled: true
    options: [
        { id: "wifi", label: "Wi-Fi", icon: "wifi" },
        { id: "bluetooth", label: "Bluetooth", icon: "bluetooth" }
    ]
    current: root.page
    onSelected: id => {
        if (id !== root.page)
            root.pageRequested(id)
    }

    // For the page's own Keys handler: true when the key was used. With
    // `activate`, the keys 1 to 9 call it with the row's index (0 to 8): the
    // page's Nth network or device; and 0 with -1, what is in use.
    function handle(event: var, activate: var): bool {
        if (!root.visible)
            return false
        if (activate && event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
            activate(event.key - Qt.Key_1)
            return true
        }
        const step = event.key === Qt.Key_Tab ? 1 : event.key === Qt.Key_Backtab ? -1 : 0
        if (step === 0)
            return false
        const count = root.pages.length
        root.pageRequested(root.pages[(root.pages.indexOf(root.page) + step + count) % count])
        return true
    }
}
