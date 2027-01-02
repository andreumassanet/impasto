// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   M A C H I N E S   P A N E L                                            │
// │   virtual machines · the ones there are, and the catalogue               │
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

// Two views behind one switch. Machines: a row each, its mark, its
// resources and its state, with the answers that state allows, and one
// opened out below it for its numbers, snapshots and removal. New: the
// catalogue, a system on the left and on the right its versions, editions
// and what the machine gets, then the fetch, whose progress takes the top of
// Machines until it is done.
ColumnLayout {
    id: root

    signal closed()

    readonly property string view: VmService.view

    spacing: Theme.panelGap

    Component.onCompleted: {
        VmService.subscribe()
        if (root.view === "new")
            VmService.loadCatalog()
    }
    Component.onDestruction: {
        VmService.release()
        VmService.picked = ""
    }

    onViewChanged: if (root.view === "new") VmService.loadCatalog()

    readonly property int rowHeight: VmService.rowHeight

    function gigabytes(bytes: real): string {
        return `${Math.round(bytes / 1073741824)} GB`
    }

    function cores(count: string): string {
        const number = parseInt(count) || 0
        return number === 0 ? "" : `${number} ${Tr.t(number === 1 ? "core" : "cores")}`
    }

    // A button on a row.
    component Round: RoundButton {
        size: 36
        iconSize: Theme.iconBar
        ground: Theme.surfaceHoverIn(QsWindow.window)
    }

    // A system's mark, on a disc.
    component Mark: Rectangle {
        id: markBox

        property string system: ""
        property int size: Theme.controlHeight

        implicitWidth: markBox.size
        implicitHeight: markBox.size
        radius: height / 2
        color: Theme.surfaceHoverIn(QsWindow.window)

        Icon {
            anchors.centerIn: parent
            name: VmService.mark(markBox.system)
            size: Math.round(markBox.size * 0.52)
            color: Theme.text
        }
    }

    // A chip that is picked or not. Children go on its right.
    component Chip: Rectangle {
        id: chip

        property string icon: ""
        property string label: ""
        property bool picked: false
        default property alias trailing: chipTail.data
        signal pressed()

        implicitWidth: chipRow.implicitWidth + 24
        implicitHeight: Theme.controlSmall
        radius: height / 2
        color: chip.picked ? Theme.accentFill
            : chipPress.containsMouse ? Theme.surfaceRaisedIn(QsWindow.window)
            : Theme.surfaceHoverIn(QsWindow.window)

        Behavior on color { ColorAnimation { duration: Theme.durationFast } }

        MouseArea {
            id: chipPress

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.pressed()
        }

        Row {
            id: chipRow

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.icon !== ""
                name: chip.icon
                size: Theme.iconSmall
                color: chip.picked ? Theme.accentOn : Theme.textMuted
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: chip.label
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: chip.picked ? Font.DemiBold : Font.Medium
                color: chip.picked ? Theme.accentOn : Theme.text
            }

            Row {
                id: chipTail

                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // A number nudged within limits.
    component Nudge: RowLayout {
        id: nudge

        property string icon: ""
        property string label: ""
        property int value: 1
        property int from: 1
        property int to: 8
        property int step: 1
        property string unit: ""
        signal changed(int value)

        spacing: 10

        Icon {
            name: nudge.icon
            size: Theme.iconMedium
            color: Theme.textMuted
        }

        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: nudge.label
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.Medium
            color: Theme.text
        }

        Round {
            size: Theme.controlSmall
            iconSize: Theme.iconSmall
            icon: "minus"
            available: nudge.value > nudge.from
            onClicked: nudge.changed(Math.max(nudge.from, nudge.value - nudge.step))
        }

        Text {
            Layout.preferredWidth: 56
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: `${nudge.value}${nudge.unit}`
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            color: Theme.text
        }

        Round {
            size: Theme.controlSmall
            iconSize: Theme.iconSmall
            icon: "plus"
            available: nudge.value < nudge.to
            onClicked: nudge.changed(Math.min(nudge.to, nudge.value + nudge.step))
        }
    }

    // ── HEAD ────────────────────────────────────────────────────────────────

    Rise {
        order: 0
        implicitWidth: 0
        implicitHeight: 0
        Layout.topMargin: Theme.panelTop - Theme.panelPadding
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.searchHeight

        // What is running and what it takes, where New has its field.
        PanelNote {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.rightMargin: Theme.panelGap
            anchors.verticalCenter: parent.verticalCenter
            visible: root.view === "machines"
            alert: VmService.error
            note: VmService.machines.length === 0 ? "" : VmService.running.length === 0 ? Tr.t("Nothing running")
                : `${VmService.running.length} ${Tr.t("running")} · `
                  + `${VmService.coresInUse} / ${VmService.hostCores} ${Tr.t("cores")} · `
                  + `${VmService.memoryInUse} / ${Math.round(VmService.hostMemory / 1073741824)} GB`

            Views { onCard: false }
        }

        SearchField {
            id: search

            anchors.fill: parent
            visible: root.view === "new"
            placeholder: Tr.t("Find a system…")
            onEdited: catalogList.currentIndex = 0

            Views {}
        }
    }

    component Views: SegmentedControl {
        current: root.view
        options: [
            { id: "machines", label: Tr.t("Machines") },
            { id: "new", label: Tr.t("New") }
        ]
        onSelected: id => {
            VmService.picked = id
            if (id === "new")
                search.input.forceActiveFocus()
        }
    }

    // ── MACHINES ────────────────────────────────────────────────────────────

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.view === "machines"

        Text {
            anchors.centerIn: parent
            visible: VmService.loaded && !VmService.ready
            width: parent.width * 0.7
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: Tr.t("Machines need quickemu, which ./setup packages installs.")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            color: Theme.textMuted
        }

        Text {
            anchors.centerIn: parent
            visible: VmService.ready && VmService.machines.length === 0 && VmService.fetching === null
            text: Tr.t("No machines yet. Pick a system in New.")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeRegular
            color: Theme.textMuted
        }

        ListView {
            id: machineList

            anchors.fill: parent
            visible: VmService.ready
            clip: true
            spacing: Theme.joinGap
            boundsBehavior: Flickable.StopAtBounds

            // The one opened out, by name.
            property string open: ""

            header: Item {
                width: machineList.width
                height: VmService.fetching !== null ? VmService.fetchHeight + Theme.panelGap : 0
                visible: VmService.fetching !== null

                Rectangle {
                    width: parent.width
                    height: VmService.fetchHeight
                    radius: Theme.radiusMedium
                    color: Theme.surfaceIn(QsWindow.window)

                    Mark {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        system: VmService.fetching?.os ?? ""
                    }

                    Column {
                        x: 66
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 66 - 60
                        spacing: 6

                        Text {
                            textFormat: Text.PlainText
                            text: VmService.fetching?.title ?? ""
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeRegular
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }

                        Rectangle {
                            width: parent.width
                            height: 6
                            radius: 3
                            color: Theme.surfaceRaisedIn(QsWindow.window)

                            Rectangle {
                                property real share: VmService.fetching?.progress ?? 0

                                width: parent.width * share
                                height: parent.height
                                radius: 3
                                color: Theme.accentFill

                                Behavior on share { Fade {} }
                            }
                        }

                        Text {
                            textFormat: Text.PlainText
                            text: `${Tr.t("Downloading")} · ${Math.round((VmService.fetching?.progress ?? 0) * 100)}%`
                            font.family: Theme.fontFamily
                            font.features: ({ "tnum": 1 })
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.textMuted
                        }
                    }

                    Round {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "close"
                        onClicked: VmService.cancelCreate()
                    }
                }
            }

            // By name, so a row outlives the list being read again every few
            // seconds, and keeps what was asked of it.
            model: ScriptModel {
                values: VmService.machines
                objectProp: "name"
            }

            delegate: Rectangle {
                id: machine

                required property var modelData
                required property int index

                readonly property bool on: machine.modelData.running
                readonly property bool paused: machine.modelData.paused
                readonly property bool opened: machineList.open === machine.modelData.name
                readonly property bool busy: VmService.busy === machine.modelData.name
                // Asked to shut down and not gone yet: the next press ends it.
                property bool asked: false

                width: machineList.width
                height: root.rowHeight + (machine.opened && !machine.on ? details.implicitHeight + 14 : 0)
                topLeftRadius: machine.index === 0 ? Theme.radiusMedium : Theme.radiusJoin
                topRightRadius: topLeftRadius
                bottomLeftRadius: machine.index === machineList.count - 1 ? Theme.radiusMedium : Theme.radiusJoin
                bottomRightRadius: bottomLeftRadius
                color: machine.on ? Theme.accentTint : Theme.surfaceIn(QsWindow.window)
                clip: true

                Behavior on height { Move {} }
                Behavior on color { ColorAnimation { duration: Theme.durationFast } }

                onOnChanged: if (!machine.on) machine.asked = false

                Item {
                    width: parent.width
                    height: root.rowHeight

                    Mark {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        system: machine.modelData.os
                        color: machine.on ? Theme.accentTintHigh : Theme.surfaceHoverIn(QsWindow.window)
                    }

                    Column {
                        x: 66
                        anchors.verticalCenter: parent.verticalCenter
                        width: 260
                        spacing: 3

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: machine.modelData.title
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeRegular
                            font.weight: Font.DemiBold
                            color: Theme.text
                        }

                        Text {
                            textFormat: Text.PlainText
                            text: [root.cores(machine.modelData.cores),
                                   machine.modelData.ram ? machine.modelData.ram.replace("G", " GB") : "",
                                   machine.modelData.disk ? `${machine.modelData.disk.replace("G", " GB")} ${Tr.t("disk")}`
                                       : root.gigabytes(machine.modelData.used)]
                                .filter(part => part !== "").join(" · ")
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: machine.on ? Theme.accentInk : Theme.textMuted
                        }
                    }

                    Row {
                        x: 360
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 8
                            height: 8
                            radius: 4
                            color: !machine.on ? Theme.indicatorDim
                                : machine.paused ? Theme.indicatorWarn : Theme.indicatorGood
                        }

                        Text {
                            textFormat: Text.PlainText
                            text: !machine.on ? (machine.modelData.snapshots.length > 0
                                    ? `${Tr.t("Off")} · ${machine.modelData.snapshots.length} ${Tr.t(machine.modelData.snapshots.length === 1 ? "snapshot" : "snapshots")}` : Tr.t("Off"))
                                : machine.paused ? Tr.t("Paused")
                                : machine.asked ? Tr.t("Shutting down")
                                : `${Tr.t("Running")} · ${VmService.uptime(machine.modelData.started)}`
                            font.family: Theme.fontFamily
                            font.features: ({ "tnum": 1 })
                            font.pixelSize: Theme.fontSizeSmall
                            color: machine.on ? Theme.text : Theme.textMuted
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Round {
                            ground: machine.on ? Theme.accentTintHigh : Theme.surfaceHoverIn(QsWindow.window)
                            visible: machine.on
                            icon: "monitor"
                            available: !machine.busy
                            onClicked: VmService.open(machine.modelData.name)
                        }

                        Round {
                            ground: machine.on ? Theme.accentTintHigh : Theme.surfaceHoverIn(QsWindow.window)
                            visible: machine.on
                            icon: machine.paused ? "play" : "pause"
                            available: !machine.busy
                            onClicked: machine.paused ? VmService.resume(machine.modelData.name)
                                                      : VmService.pause(machine.modelData.name)
                        }

                        // Shut down as a power button does; pressed again, end it.
                        Round {
                            ground: machine.on ? Theme.accentTintHigh : Theme.surfaceHoverIn(QsWindow.window)
                            visible: machine.on
                            icon: machine.asked ? "bolt" : "power"
                            iconColor: Theme.indicatorBad
                            available: !machine.busy
                            onClicked: {
                                if (machine.asked) {
                                    VmService.kill(machine.modelData.name)
                                } else {
                                    machine.asked = true
                                    VmService.stop(machine.modelData.name)
                                }
                            }
                        }

                        Round {
                            visible: !machine.on
                            icon: machine.opened ? "up" : "dots"
                            onClicked: machineList.open = machine.opened ? "" : machine.modelData.name
                        }

                        Round {
                            visible: !machine.on
                            icon: "play"
                            active: true
                            available: !machine.busy
                            onClicked: VmService.start(machine.modelData.name)
                        }
                    }
                }

                // ── OPENED OUT ──────────────────────────────────────────────

                ColumnLayout {
                    id: details

                    x: 66
                    y: root.rowHeight
                    width: parent.width - 66 - 16
                    visible: machine.opened && !machine.on
                    spacing: 10

                    Nudge {
                        Layout.fillWidth: true
                        icon: "cpu"
                        label: Tr.t("Cores")
                        value: parseInt(machine.modelData.cores) || 2
                        to: VmService.hostCores
                        onChanged: value => VmService.setCores(machine.modelData.name, value)
                    }

                    Nudge {
                        Layout.fillWidth: true
                        icon: "memory"
                        label: Tr.t("Memory")
                        value: parseInt(machine.modelData.ram) || 4
                        to: Math.max(1, Math.floor(VmService.hostMemory / 1073741824) - 2)
                        unit: " GB"
                        onChanged: value => VmService.setMemory(machine.modelData.name, value)
                    }

                    // Snapshots: one to take now, and each kept to go back to.
                    // The disk is made on the first boot, so not before.
                    Flow {
                        Layout.fillWidth: true
                        visible: machine.modelData.booted
                        spacing: 6

                        Chip {
                            icon: "camera"
                            label: Tr.t("Take a snapshot")
                            onPressed: VmService.snapshot(machine.modelData.name, "create",
                                Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH.mm"))
                        }

                        // Restoring takes the disk back, so it arms on the first
                        // press; the cross removes the snapshot.
                        Repeater {
                            model: machine.modelData.snapshots

                            Chip {
                                id: kept

                                required property var modelData
                                property bool armed: false

                                label: kept.armed ? Tr.t("Restore %1?").replace("%1", kept.modelData.tag)
                                    : kept.modelData.tag
                                icon: "restart"
                                picked: kept.armed
                                onPressed: {
                                    if (kept.armed)
                                        VmService.snapshot(machine.modelData.name, "apply", kept.modelData.tag)
                                    kept.armed = !kept.armed
                                }

                                Icon {
                                    name: "close"
                                    size: Theme.iconSmall
                                    color: kept.armed ? Theme.accentOn : Theme.textMuted

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -6
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: VmService.snapshot(machine.modelData.name, "delete", kept.modelData.tag)
                                    }
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Item { Layout.fillWidth: true }

                        PillButton {
                            id: removal

                            text: removal.armed ? Tr.t("Delete it and its disk") : Tr.t("Delete")
                            icon: "trash"
                            confirm: true
                            onClicked: VmService.remove(machine.modelData.name)
                        }
                    }
                }
            }
        }
    }

    // ── NEW ─────────────────────────────────────────────────────────────────

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.view === "new"
        spacing: Theme.panelGap

        readonly property var systems: VmService.catalog.filter(system =>
            search.text === "" || system.name.toLowerCase().includes(search.text.toLowerCase()))

        ListView {
            id: catalogList

            Layout.preferredWidth: 280
            Layout.fillHeight: true
            clip: true
            spacing: Theme.joinGap
            boundsBehavior: Flickable.StopAtBounds
            model: parent.systems
            currentIndex: 0

            Text {
                anchors.centerIn: parent
                visible: VmService.catalogLoading
                text: Tr.t("Reading the catalogue…")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                color: Theme.textMuted
            }

            delegate: JoinedRow {
                id: system

                required property var modelData
                required property int index

                width: catalogList.width
                first: system.index === 0
                last: system.index === catalogList.count - 1
                icon: VmService.mark(system.modelData.os)
                active: ListView.isCurrentItem
                title: system.modelData.name
                detail: system.modelData.releases.slice().reverse().slice(0, 3)
                    .map(entry => entry.release).join(" · ")
                onClicked: catalogList.currentIndex = system.index
            }
        }

        // The one chosen.
        Rectangle {
            id: chosen

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radiusMedium
            color: Theme.surfaceIn(QsWindow.window)
            visible: chosen.system !== null

            readonly property var system: catalogList.model[catalogList.currentIndex] ?? null
            readonly property var releases: chosen.system ? chosen.system.releases.slice().reverse() : []
            property int releaseIndex: 0
            readonly property var release: chosen.releases[chosen.releaseIndex] ?? null
            readonly property var editions: chosen.release?.editions ?? []
            property string edition: ""

            onSystemChanged: {
                chosen.releaseIndex = 0
                chosen.edition = ""
                // Its own default, over the size nudged for the last one.
                chosen.disk = chosen.system?.os === "windows" ? 64 : 32
            }
            onReleaseChanged: {
                const editions = chosen.release?.editions ?? []
                if (editions.indexOf(chosen.edition) < 0)
                    chosen.edition = editions[0] ?? ""
            }

            property int cores: Math.min(4, Math.max(1, Math.floor(VmService.hostCores / 2)))
            property int memory: Math.min(8, Math.max(2, Math.floor(VmService.hostMemory / 1073741824 / 2)))
            property int disk: 32

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.rowPadding
                spacing: 10

                RowLayout {
                    spacing: 14

                    Mark {
                        system: chosen.system?.os ?? ""
                        size: 52
                    }

                    Text {
                        textFormat: Text.PlainText
                        text: chosen.system?.name ?? ""
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }
                }

                Text {
                    text: Tr.t("Version")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: chosen.releases.slice(0, 8)

                        Chip {
                            required property var modelData
                            required property int index

                            label: modelData.release
                            picked: chosen.releaseIndex === index
                            onPressed: chosen.releaseIndex = index
                        }
                    }
                }

                Text {
                    visible: chosen.editions.length > 0
                    text: Tr.t("Edition")
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                // Editions can be many (Windows has a language each), so they
                // scroll in a band of their own.
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(editionFlow.implicitHeight, 2 * Theme.controlSmall + 6)
                    visible: chosen.editions.length > 0
                    contentHeight: editionFlow.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Flow {
                        id: editionFlow

                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: chosen.editions

                            Chip {
                                required property string modelData

                                label: modelData
                                picked: chosen.edition === modelData
                                onPressed: chosen.edition = modelData
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Nudge {
                    Layout.fillWidth: true
                    icon: "cpu"
                    label: Tr.t("Cores")
                    value: chosen.cores
                    to: VmService.hostCores
                    onChanged: value => chosen.cores = value
                }

                Nudge {
                    Layout.fillWidth: true
                    icon: "memory"
                    label: Tr.t("Memory")
                    value: chosen.memory
                    to: Math.max(1, Math.floor(VmService.hostMemory / 1073741824) - 2)
                    unit: " GB"
                    onChanged: value => chosen.memory = value
                }

                Nudge {
                    Layout.fillWidth: true
                    icon: "disk"
                    label: Tr.t("Disk")
                    value: chosen.disk
                    from: 8
                    to: 512
                    step: 8
                    unit: " GB"
                    onChanged: value => chosen.disk = value
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: VmService.error
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.indicatorBad
                    }

                    PillButton {
                        text: Tr.t("Download and create")
                        icon: "download"
                        active: true
                        enabled: VmService.ready && VmService.fetching === null && chosen.release !== null
                        implicitHeight: Theme.segmentHeight
                        onClicked: {
                            VmService.create(chosen.system, chosen.release.release, chosen.edition,
                                             chosen.cores, chosen.memory, chosen.disk)
                            VmService.picked = "machines"
                        }
                    }
                }
            }
        }
    }
}
