// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   B L U E T O O T H   D E T A I L                                        │
// │   paired and nearby bluetooth devices                                    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts
import Quickshell

import "../../theme"
import "../../services"
import "../../components"

// The page behind the Bluetooth tile: the adapter's card and its switch, then
// the devices. `connected` is writable on a device, so connecting is a
// property assignment and the state comes back over D-Bus.
//
// Discovery runs only while this view exists: a lingering scan costs power and
// floods the list.
ColumnLayout {
    id: root

    signal back()
    signal pageRequested(string panel)

    // Off when opened from the bar, with nothing to go back to.
    property bool backable: true

    // Unnamed devices are folded away rather than dropped.
    property bool showUnnamed: false

    readonly property var listed: root.showUnnamed
        ? BluetoothService.devices.concat(BluetoothService.unnamedDevices)
        : BluetoothService.devices

    Keys.onPressed: event => event.accepted =
        heading.handle(event, index => root.activate(index))

    // The Nth device in the list: pair, connect or disconnect it.
    function activate(index: int): void {
        if (index >= 0 && index < root.listed.length)
            BluetoothService.connectDevice(root.listed[index])
    }

    // Once the adapter is up, not when it is asked: BlueZ refuses to look
    // for devices with it still off.
    Connections {
        target: BluetoothService

        function onEnabledChanged(): void {
            if (BluetoothService.enabled)
                BluetoothService.setDiscovering(true)
        }
    }

    spacing: 0

    Component.onCompleted: {
        if (BluetoothService.enabled)
            BluetoothService.setDiscovering(true)
        // Focus on open, or Tab goes to whatever had the keyboard before.
        if (root.backable)
            root.forceActiveFocus()
    }
    Component.onDestruction: BluetoothService.setDiscovering(false)

    DetailHeading {
        id: heading

        backable: root.backable
        page: "bluetooth"
        onBack: root.back()
        onPageRequested: panel => root.pageRequested(panel)
    }

    Rise {
        implicitWidth: 0
        implicitHeight: 0
        order: 1
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.detailHero
        Layout.topMargin: Theme.detailGap

        DetailHero {
            anchors.fill: parent
            icon: BluetoothService.icon
            on: BluetoothService.enabled
            available: BluetoothService.available
            title: "Bluetooth"
            detail: BluetoothService.enabled ? BluetoothService.summary : Tr.t("Adapter off")
            onToggled: BluetoothService.toggle()
        }
    }

    Rise {
        implicitWidth: 0
        implicitHeight: 0
        order: 2
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.detailTitle

        DetailSection {
            title: Tr.t("Devices")

            aside: Text {
                visible: BluetoothService.discovering
                text: Tr.t("Looking for devices…")
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textFaint
            }
        }
    }

    Rise {
        implicitWidth: 0
        implicitHeight: 0
        order: 3
        Layout.fillWidth: true
        Layout.fillHeight: true

        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Theme.detailTitle / 2
            visible: root.listed.length === 0
            textFormat: Text.PlainText
            text: BluetoothService.enabled ? Tr.t("Nothing found yet") : Tr.t("Turn Bluetooth on to see devices")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }

        ListView {
            id: list

            anchors.fill: parent
            visible: root.listed.length > 0
            clip: true
            spacing: Theme.joinGap
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: root.listed
                comparisonMode: ObjectComparison.Identity
            }

            delegate: Item {
                id: entry

                required property var modelData
                required property int index

                // A device paired from here connects once the pairing is done.
                property bool wasPairing: false

                width: ListView.view.width
                height: Theme.rowHeight

                Connections {
                    target: entry.modelData

                    function onPairedChanged(): void {
                        if (entry.wasPairing && entry.modelData.paired) {
                            entry.wasPairing = false
                            entry.modelData.connected = true
                        }
                    }
                }

                ChoiceRow {
                    id: line

                    height: parent.height
                    place: entry.index
                    count: list.count
                    active: entry.modelData.connected
                    icon: BluetoothService.deviceIcon(entry.modelData)
                    // The address rather than BlueZ's Alias, which for a
                    // device with no name is the address with dashes.
                    title: BluetoothService.isNamed(entry.modelData)
                        ? entry.modelData.name : entry.modelData.address
                    note: entry.modelData.pairing ? Tr.t("Pairing…")
                        : entry.modelData.batteryAvailable ? `${Math.round(entry.modelData.battery * 100)}%`
                        : entry.modelData.paired && !entry.modelData.connected ? Tr.t("Paired") : ""
                    onClicked: {
                        if (!entry.modelData.paired)
                            entry.wasPairing = true
                        BluetoothService.connectDevice(entry.modelData)
                    }

                    // Forget, on a paired device under the pointer.
                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: entry.modelData.paired && (line.hovered || hovered)
                        icon: "trash"
                        iconColor: hovered ? Theme.red : Theme.textMuted
                        onClicked: BluetoothService.forgetDevice(entry.modelData)
                    }
                }

                // The right button forgets a paired device, as the bin does.
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: {
                        if (entry.modelData.paired)
                            BluetoothService.forgetDevice(entry.modelData)
                    }
                }
            }
        }
    }

    // The fold for devices without a name.
    TextAction {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 10
        Layout.preferredHeight: Theme.fontSizeSmall + 4
        visible: BluetoothService.unnamedCount > 0
        icon: root.showUnnamed ? "up" : "down"
        text: BluetoothService.unnamedCount === 1
            ? Tr.t("1 unnamed device nearby")
            : Tr.t("%1 unnamed devices nearby").arg(BluetoothService.unnamedCount)
        onClicked: root.showUnnamed = !root.showUnnamed
    }
}
