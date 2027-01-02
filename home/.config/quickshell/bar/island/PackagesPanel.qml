// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   P A C K A G E S   P A N E L                                            │
// │   package browser · updates, installed and search                        │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// Three lists under one field: updates, installed, and what the repositories
// and the AUR offer, switched on the right of the field or with Tab. The field
// filters the first two and searches the third. Laid out like the launcher,
// plus the actions on a whole list at its foot.
//
// Install, Remove and Update run in a terminal (`PackagesService.open`);
// nothing here changes the system directly.
ColumnLayout {
    id: root

    signal closed()

    PointerGate { id: pointer }

    spacing: Theme.panelGap

    readonly property string view: PackagesService.view
    readonly property var rows: PackagesService.rows

    Component.onCompleted: {
        field.input.forceActiveFocus()
        UpdatesService.subscribe()
        PackagesService.load()
    }

    Component.onDestruction: {
        UpdatesService.release()
        PackagesService.query = ""
    }

    function move(delta: int): void {
        const count = root.rows.length
        if (count === 0)
            return
        list.currentIndex = (list.currentIndex + delta + count) % count
        list.positionViewAtIndex(list.currentIndex, ListView.Contain)
    }

    // The terminal takes the keyboard, so the island closes.
    function act(action: var): void {
        action()
        root.closed()
    }

    // Enter installs from Find and does nothing elsewhere. Removing takes a
    // click on the row's button, and updates are applied all at once from the
    // foot.
    function activateSelected(): void {
        const row = root.rows[list.currentIndex]
        if (root.view === "find" && PackagesService.installable(row))
            root.act(() => PackagesService.install(row))
    }

    // ── FIELD ───────────────────────────────────────────────────────────────

    function press(event: var): void {
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter: root.activateSelected(); break
        case Qt.Key_Up: root.move(-1); break
        case Qt.Key_Down: root.move(1); break
        case Qt.Key_Tab: PackagesService.step(1); break
        case Qt.Key_Backtab: PackagesService.step(-1); break
        default: return
        }
        event.accepted = true
    }

    Rise {
        order: 0
        implicitWidth: 0
        implicitHeight: 0
        Layout.topMargin: Theme.panelTop - Theme.panelPadding
        Layout.fillWidth: true
        Layout.preferredHeight: PackagesService.fieldHeight

        SearchField {
            id: field

            anchors.fill: parent
            text: PackagesService.query
            placeholder: Tr.t(root.view === "find"
                ? (PackagesService.loaded && PackagesService.helper === ""
                    ? "Find a package in the repositories…" : "Find a package…")
                : root.view === "updates" ? "Filter the updates…" : "Filter what is installed…")
            onEdited: text => PackagesService.query = text
            onPressed: event => root.press(event)

            SegmentedControl {
                current: root.view
                options: PackagesService.views.map(entry => ({
                    id: entry.id,
                    label: entry.id === "updates" && UpdatesService.count > 0
                        ? `${Tr.t(entry.label)} · ${UpdatesService.count}` : Tr.t(entry.label)
                }))
                onSelected: id => {
                    PackagesService.view = id
                    field.input.forceActiveFocus()
                }
            }
        }
    }

    // ── ROWS ────────────────────────────────────────────────────────────────

    Rise {
        order: 1
        implicitWidth: 0
        implicitHeight: 0
        Layout.fillWidth: true
        Layout.fillHeight: true

        // Explicit empty state.
        Text {
            anchors.centerIn: parent
            width: parent.width - 80
            visible: PackagesService.listing && root.rows.length === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: {
                const term = PackagesService.term
                if (root.view === "updates")
                    return Tr.t(term === "" ? "Everything is up to date." : "No pending update is called that.")
                if (root.view === "installed")
                    return Tr.t(!PackagesService.loaded ? "Reading the database…" : "Nothing installed is called that.")
                if (PackagesService.searching || term !== PackagesService.foundTerm)
                    return Tr.t("Searching…")
                return Tr.t("Nothing is called that.")
            }
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            color: Theme.textMuted
        }

        ListView {
            id: list

            anchors.fill: parent
            clip: true
            model: ScriptModel {
                values: root.rows
                objectProp: "name"

                // Back to the top once the rows have landed, not when the list
                // changes: a row inserted above the selection would shift it.
                onValuesChanged: {
                    list.forceLayout()
                    list.currentIndex = 0
                    list.positionViewAtBeginning()
                }
            }
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: 0

            add: Transition { Fade { property: "opacity"; from: 0; to: 1; duration: Theme.durationFast } }
            remove: Transition { Fade { property: "opacity"; to: 0; duration: Theme.durationFast } }
            displaced: Transition {
                Move { property: "y" }
                Fade { property: "opacity"; to: 1 }
            }

            highlightFollowsCurrentItem: false
            highlight: Rectangle {
                visible: list.count > 0
                y: Math.max(0, list.currentIndex) * PackagesService.rowHeight
                width: list.width
                height: PackagesService.rowHeight
                radius: Theme.radiusMedium
                color: Theme.accentTint

                Behavior on y { Move {} }
            }

            delegate: Item {
                id: row

                required property var modelData
                required property int index

                readonly property bool selected: list.currentIndex === row.index
                readonly property bool aur: row.modelData.source === "aur"
                readonly property bool update: root.view === "updates"
                readonly property bool isInstalled: row.modelData.installed === true
                readonly property bool here: root.view === "find" && row.isInstalled
                readonly property bool hovered: rowHover.hovered
                readonly property color quiet: row.selected ? Theme.accentInk : Theme.textMuted

                width: list.width
                height: PackagesService.rowHeight

                HoverHandler { id: rowHover }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: event => {
                        if (pointer.moved(row, event))
                            list.currentIndex = row.index
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: Theme.rowGap

                    // The row's kind on a disc: pending, installed or
                    // available, with AUR packages in the accent.
                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        radius: width / 2
                        color: row.selected ? Theme.accentTintHigh : Theme.surfaceIn(QsWindow.window)

                        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                        Icon {
                            anchors.centerIn: parent
                            name: row.update ? "update" : row.here ? "check" : "package"
                            size: Theme.iconMedium
                            color: row.selected || row.update || row.aur || row.here
                                ? Theme.accentInk : Theme.textMuted
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                Layout.maximumWidth: 320
                                textFormat: Text.PlainText
                                text: row.modelData.name
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeRegular
                                font.weight: row.selected ? Font.DemiBold : Font.Medium
                                color: Theme.text
                            }

                            Text {
                                Layout.maximumWidth: 140
                                visible: !row.update && text !== ""
                                textFormat: Text.PlainText
                                text: row.modelData.version ?? ""
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                font.features: ({ "tnum": 1 })
                                color: row.quiet
                            }

                            // The source, when known: the repository a search
                            // found it in, or the AUR, which is worth checking
                            // before installing.
                            Text {
                                visible: text !== ""
                                textFormat: Text.PlainText
                                text: row.aur ? "AUR" : (root.view === "find" ? (row.modelData.source ?? "") : "")
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                font.weight: Font.DemiBold
                                color: row.aur ? Theme.accentInk : row.quiet
                            }

                            Text {
                                visible: row.modelData.outOfDate === true
                                text: Tr.t("out of date")
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLabel
                                color: Theme.indicatorWarn
                            }

                            Item { Layout.fillWidth: true }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            textFormat: Text.PlainText
                            text: row.modelData.description ?? ""
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: row.quiet
                        }
                    }

                    // An update says what it was and what it will be.
                    RowLayout {
                        visible: row.update
                        spacing: 6

                        Text {
                            textFormat: Text.PlainText
                            text: row.modelData.from ?? ""
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.features: ({ "tnum": 1 })
                            color: row.quiet
                        }

                        Icon {
                            name: "arrowright"
                            size: Theme.iconSmall
                            color: row.quiet
                        }

                        Text {
                            textFormat: Text.PlainText
                            text: row.modelData.to ?? ""
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                            font.features: ({ "tnum": 1 })
                            color: Theme.text
                        }
                    }

                    // Installed size, or an AUR package's popularity.
                    Text {
                        visible: !row.update && !action.visible && text !== ""
                        // Meta packages have no size, and "0.00 B" would look
                        // like an error.
                        textFormat: Text.PlainText
                        text: root.view === "installed"
                            ? ((row.modelData.size ?? "").startsWith("0.00") ? "" : (row.modelData.size ?? ""))
                            : (row.aur ? Tr.t("%1 votes").arg(row.modelData.votes ?? 0) : "")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: ({ "tnum": 1 })
                        color: row.quiet
                    }

                    Text {
                        visible: row.here && !action.visible
                        text: Tr.t("Installed")
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.accentInk
                    }

                    // The row's single action. Install shows on the selected
                    // row, since Enter triggers it; Remove only on hover,
                    // since only a click does.
                    PillButton {
                        id: action

                        visible: !row.update && (row.isInstalled
                            ? row.hovered
                            : row.selected && PackagesService.installable(row.modelData))
                        text: Tr.t(row.isInstalled ? "Remove" : "Install")
                        icon: row.isInstalled ? "trash" : "download"
                        active: !row.isInstalled
                        enabled: !PackagesService.busy
                        implicitHeight: Theme.controlSmall
                        onClicked: root.act(row.isInstalled
                            ? () => PackagesService.remove(row.modelData)
                            : () => PackagesService.install(row.modelData))
                    }
                }
            }
        }
    }

    // ── FOOT ────────────────────────────────────────────────────────────────
    //
    // What a list is missing, and the actions on the whole of it.

    RowLayout {
        visible: PackagesService.footed
        Layout.fillWidth: true
        Layout.preferredHeight: PackagesService.footerHeight
        spacing: Theme.panelGap

        SegmentedControl {
            visible: root.view === "installed"
            onCard: false
            current: PackagesService.installedFilter
            enabled: PackagesService.term === ""
            options: [
                { id: "mine", label: Tr.t("By you") },
                { id: "all",  label: Tr.t("All") },
                { id: "aur",  label: "AUR" }
            ]
            onSelected: id => {
                PackagesService.installedFilter = id
                field.input.forceActiveFocus()
            }
        }

        Text {
            Layout.fillWidth: true
            leftPadding: 6
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: {
                if (root.view === "installed")
                    return ""
                const silent = Tr.t("the AUR did not answer")
                if (root.view === "find")
                    return silent.charAt(0).toUpperCase() + silent.slice(1)
                // The fallback reads the last synced database, so zero from it
                // does not mean up to date.
                const parts = []
                if (UpdatesService.tool === "pacman")
                    parts.push(Tr.t("as of the last sync"))
                if (!UpdatesService.aur && UpdatesService.age !== "")
                    parts.push(silent)
                if (UpdatesService.age !== "" && !UpdatesService.checking)
                    parts.push(Tr.t("checked %1").arg(UpdatesService.age))
                const line = parts.join(" · ")
                return line.charAt(0).toUpperCase() + line.slice(1)
            }
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }

        PillButton {
            visible: root.view === "updates"
            text: Tr.t(UpdatesService.checking ? "Checking…" : "Check")
            icon: "refresh"
            enabled: !UpdatesService.checking
            implicitHeight: Theme.segmentHeight
            onClicked: UpdatesService.refresh()
        }

        PillButton {
            visible: root.view === "updates"
            text: Tr.t("Update everything")
            icon: "update"
            active: true
            enabled: UpdatesService.count > 0 && !PackagesService.busy
            implicitHeight: Theme.segmentHeight
            onClicked: root.act(() => PackagesService.upgrade())
        }
    }
}
