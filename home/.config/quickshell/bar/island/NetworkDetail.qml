// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   N E T W O R K   D E T A I L                                            │
// │   wifi networks in range                                                 │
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

// The list behind the Wi-Fi tile. A known network connects on click; a new
// one opens a password field in place.
ColumnLayout {
    id: root

    signal back()

    // No back arrow when opened from the bar, where there is nothing to go
    // back to.
    property bool backable: true

    property string expanded: ""
    signal pageRequested(string panel)

    // The password field keeps Tab while it is open.
    Keys.onPressed: event => event.accepted = root.expanded === "" && tabs.handle(event, index => root.activate(index))

    // The Nth network: connect a known or open one, disconnect the active
    // one, or ask for the password of a secured new one.
    function activate(index: int): void {
        const network = NetworkService.networks[index]
        if (!network)
            return
        if (network.active)
            NetworkService.disconnect(network.ssid)
        else if (network.known || !network.secure)
            NetworkService.connect(network.ssid)
        else {
            root.expanded = network.ssid
            // A number key can name a row that is out of view.
            list.positionViewAtIndex(index, ListView.Contain)
        }
    }

    spacing: Theme.cardGap

    Component.onCompleted: {
        NetworkService.scan(false)
        // Focus on open, or Tab goes to whatever had the keyboard before.
        if (tabs.visible)
            root.forceActiveFocus()
    }

    // A failure is news once, not the next time the panel opens.
    Component.onDestruction: NetworkService.failedSsid = ""

    // Only in the island: the module card has no panel to switch to.
    ConnectivityTabs {
        id: tabs

        visible: root.backable
        page: "wifi"
        onPageRequested: panel => root.pageRequested(panel)
    }

    // The heading a module's card has (`ModuleCard`), with the back arrow in
    // front of it when there is somewhere to go back to.
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.cardMark
        spacing: 12

        IconButton {
            icon: "󰅁"
            iconSize: 14
            visible: root.backable
            onClicked: root.back()
        }

        RingIndicator {
            Layout.preferredWidth: Theme.cardMark
            Layout.preferredHeight: Theme.cardMark
            thickness: 3
            progress: 0
            trackColor: Theme.indicatorDim

            Text {
                anchors.centerIn: parent
                text: NetworkService.icon
                font.family: Theme.fontMono
                font.pixelSize: 18
                color: NetworkService.radioOn ? Theme.indicator : Theme.textMuted
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: "Wi-Fi"
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: Theme.text
            }

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: NetworkService.radioOn
                    ? (NetworkService.scanning ? Tr.t("Scanning…") : NetworkService.connectionName)
                    : Tr.t("Radio off")
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.textMuted
            }
        }

        Text {
            visible: NetworkService.radioOn
            text: Tr.t("Rescan")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: rescanMouse.containsMouse ? Theme.accent : Theme.textMuted

            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            MouseArea {
                id: rescanMouse
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                enabled: !NetworkService.scanning
                cursorShape: Qt.PointingHandCursor
                onClicked: NetworkService.scan(true)
            }
        }

        ToggleSwitch {
            checked: NetworkService.radioOn
            onToggled: checked => NetworkService.setWifi(checked)
        }
    }

    PillButton {
        Layout.fillWidth: true
        visible: NetworkService.portal
        active: true
        text: Tr.t("Sign in to reach the internet")
        onClicked: NetworkService.signIn()
    }

    Text {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: NetworkService.networks.length === 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: NetworkService.radioOn
            ? Tr.t(NetworkService.scanning ? "Looking for networks…" : "Nothing in range")
            : Tr.t("Turn Wi-Fi on to see what is around")
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.textMuted
    }

    ListView {
        id: list

        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: NetworkService.networks.length > 0
        clip: true
        spacing: 4
        model: ScriptModel {
            values: NetworkService.networks
            objectProp: "ssid"
        }
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: entry

            required property var modelData
            readonly property bool open: root.expanded === entry.modelData.ssid
            readonly property bool busy: NetworkService.busySsid === entry.modelData.ssid

            width: ListView.view.width
            height: entry.open ? 88 : 48
            radius: Theme.radiusMedium
            color: entry.modelData.active || entryMouse.containsMouse || entry.open
                ? Theme.surfaceHoverIn(QsWindow.window) : Theme.surfaceIn(QsWindow.window)
            border.color: entry.modelData.active ? Theme.accent : Theme.borderIn(QsWindow.window)
            border.width: 1
            clip: true

            // The row stays open, password and all, while another action runs.
            function submit(): void {
                if (NetworkService.connect(entry.modelData.ssid, password.text))
                    root.expanded = ""
            }

            Behavior on height {
                NumberAnimation { duration: Theme.durationFast; easing.type: Theme.easing }
            }
            Behavior on color { ColorAnimation { duration: Theme.durationFast } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    spacing: 10

                    Text {
                        text: NetworkService.strengthIcon(entry.modelData.signal)
                        font.family: Theme.fontMono
                        font.pixelSize: 15
                        color: entry.modelData.active ? Theme.accent : Theme.textMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: entry.modelData.ssid
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: entry.modelData.active ? Font.DemiBold : Font.Normal
                            color: entry.modelData.active ? Theme.accent : Theme.text
                        }

                        Text {
                            Layout.fillWidth: true
                            text: {
                                if (entry.busy) return Tr.t("Working…")
                                if (entry.modelData.active)
                                    return Tr.t(NetworkService.offline ? "Connected, no internet" : "Connected")
                                if (NetworkService.failedSsid === entry.modelData.ssid)
                                    return NetworkService.failure === 2
                                        ? Tr.t("Wrong password") : Tr.t("Could not connect")
                                const bits = [`${entry.modelData.signal}%`]
                                if (entry.modelData.secure) bits.push(Tr.t("secured"))
                                if (entry.modelData.known) bits.push(Tr.t("saved"))
                                return bits.join(" · ")
                            }
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.textMuted
                        }
                    }

                    Text {
                        visible: entry.modelData.secure && !entry.modelData.active
                        text: "󰌾"
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        color: Theme.textMuted
                    }

                    Text {
                        visible: entry.modelData.active
                        text: "󰄬"
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                        color: Theme.accent
                    }
                }

                // Only drawn once the row has opened for it.
                RowLayout {
                    Layout.fillWidth: true
                    visible: entry.open
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        radius: Theme.radiusSmall
                        color: Theme.island
                        border.color: password.activeFocus ? Theme.accent : Theme.borderIn(QsWindow.window)
                        border.width: 1

                        TextInput {
                            id: password

                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.text
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.accentText
                            selectByMouse: true

                            // A hidden field keeps the keyboard, so it is
                            // taken on opening and handed back on closing.
                            onVisibleChanged: {
                                if (visible)
                                    forceActiveFocus()
                                else if (activeFocus)
                                    root.forceActiveFocus()
                            }
                            // A row scrolled into being is already open.
                            Component.onCompleted: if (entry.open) forceActiveFocus()

                            onAccepted: entry.submit()
                            Keys.onEscapePressed: root.expanded = ""

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: password.text === ""
                                text: Tr.t("Password")
                                font: password.font
                                color: Theme.textMuted
                            }
                        }
                    }

                    PillButton {
                        text: Tr.t("Connect")
                        active: true
                        onClicked: entry.submit()
                    }
                }
            }

            MouseArea {
                id: entryMouse
                anchors.fill: parent
                anchors.bottomMargin: entry.open ? 44 : 0
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (entry.modelData.active) {
                        NetworkService.disconnect(entry.modelData.ssid)
                    } else if (entry.modelData.known || !entry.modelData.secure) {
                        NetworkService.connect(entry.modelData.ssid)
                    } else {
                        root.expanded = entry.open ? "" : entry.modelData.ssid
                    }
                }
            }
        }
    }
}
