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

// The page behind the Wi-Fi tile: the network in use on a card with the
// radio's switch, then the others in range. A known network connects on
// click; a new one opens a password field under its row.
ColumnLayout {
    id: root

    signal back()
    signal pageRequested(string panel)

    // Off when opened from the bar, with nothing to go back to.
    property bool backable: true

    // The network whose password is being asked for.
    property string expanded: ""

    readonly property var current: NetworkService.networks.find(network => network.active) ?? null
    readonly property var others: NetworkService.networks.filter(network => !network.active)

    // The password field keeps Tab while it is open.
    Keys.onPressed: event => event.accepted = root.expanded === ""
        && heading.handle(event, index => root.activate(index))

    // The Nth of the others: connect a known or open one, or ask for the
    // password of a secured new one. -1 leaves the one in use.
    function activate(index: int): void {
        const network = index < 0 ? root.current : root.others[index]
        if (!network)
            return
        if (network.active)
            NetworkService.disconnect(network.ssid)
        else if (!network.secure || (network.known && !root.refused(network.ssid)))
            NetworkService.connect(network.ssid)
        else
            root.expanded = root.expanded === network.ssid ? "" : network.ssid
    }

    function refused(ssid: string): bool {
        return NetworkService.refused && NetworkService.failedSsid === ssid
    }

    spacing: 0

    // A failure is news once, not the next time the page opens.
    Component.onDestruction: NetworkService.failedSsid = ""

    Component.onCompleted: {
        NetworkService.scan(false)
        // Focus on open, or Tab goes to whatever had the keyboard before.
        if (root.backable)
            root.forceActiveFocus()
    }

    DetailHeading {
        id: heading

        backable: root.backable
        page: "wifi"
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
            icon: NetworkService.wiredConnected ? "wifi" : NetworkService.icon
            on: NetworkService.radioOn
            title: root.current ? root.current.ssid : "Wi-Fi"
            detail: !NetworkService.radioOn ? Tr.t("Radio off")
                : root.current && NetworkService.busySsid === root.current.ssid ? Tr.t("Working…")
                : root.current && NetworkService.portal ? Tr.t("Sign in to reach the internet")
                : root.current ? Tr.t(NetworkService.offline ? "No internet" : "Connected")
                : NetworkService.scanning ? Tr.t("Scanning…") : NetworkService.connectionName
            action: !root.current ? "" : NetworkService.portal ? Tr.t("Sign in") : Tr.t("Disconnect")
            onActed: {
                if (NetworkService.portal)
                    NetworkService.signIn()
                else
                    root.activate(-1)
            }
            onToggled: NetworkService.setWifi(!NetworkService.radioOn)
        }
    }

    Rise {
        implicitWidth: 0
        implicitHeight: 0
        order: 2
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.detailTitle

        DetailSection {
            title: root.current ? Tr.t("Other networks") : Tr.t("Networks")

            aside: TextAction {
                visible: NetworkService.radioOn
                enabled: !NetworkService.scanning
                spinning: NetworkService.scanning
                icon: "refresh"
                text: Tr.t("Rescan")
                onClicked: NetworkService.scan(true)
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
            visible: root.others.length === 0
            textFormat: Text.PlainText
            text: !NetworkService.radioOn ? Tr.t("Turn Wi-Fi on to see what is around")
                : Tr.t(NetworkService.scanning ? "Looking for networks…" : "Nothing in range")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.textMuted
        }

        ListView {
            id: list

            anchors.fill: parent
            visible: root.others.length > 0
            clip: true
            spacing: Theme.joinGap
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: root.others
                objectProp: "ssid"
            }

            delegate: Column {
                id: entry

                required property var modelData
                required property int index

                readonly property bool open: root.expanded === entry.modelData.ssid
                readonly property bool busy: NetworkService.busySsid === entry.modelData.ssid
                readonly property bool last: entry.index === list.count - 1

                width: ListView.view.width
                spacing: Theme.joinGap

                ChoiceRow {
                    first: entry.index === 0
                    last: entry.last && !entry.open
                    icon: "wifi"
                    iconLevel: entry.modelData.signal / 100
                    title: entry.modelData.ssid
                    note: entry.busy ? Tr.t("Working…")
                        : root.refused(entry.modelData.ssid) ? Tr.t("Wrong password")
                        : NetworkService.failedSsid === entry.modelData.ssid ? Tr.t("Could not connect")
                        : entry.modelData.known ? Tr.t("Saved")
                        : entry.modelData.secure ? "" : Tr.t("Open network")
                    onClicked: root.activate(entry.index)

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: entry.modelData.secure
                        name: "lock"
                        size: Theme.iconBar
                        color: Theme.textFaint
                    }
                }

                // The password, joined to the row that asks for it.
                Rectangle {
                    width: parent.width
                    height: Theme.rowTall
                    visible: entry.open
                    topLeftRadius: Theme.radiusJoin
                    topRightRadius: Theme.radiusJoin
                    bottomLeftRadius: entry.last ? Theme.radiusMedium : Theme.radiusJoin
                    bottomRightRadius: bottomLeftRadius
                    color: Theme.surfaceIn(QsWindow.window)

                    onVisibleChanged: {
                        if (visible) {
                            password.clear()
                            password.forceActiveFocus()
                            list.positionViewAtIndex(entry.index, ListView.Contain)
                        }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: connect.left
                        anchors.margins: Theme.panelGap
                        anchors.verticalCenter: parent.verticalCenter
                        height: Theme.controlHeight
                        radius: Theme.radiusSmall
                        color: Theme.surfaceHoverIn(QsWindow.window)

                        TextInput {
                            id: password

                            function send(): void {
                                // The field stays, password and all, while
                                // another action runs.
                                if (!NetworkService.connect(entry.modelData.ssid, password.text))
                                    return
                                root.expanded = ""
                                root.forceActiveFocus()
                            }

                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            echoMode: TextInput.Password
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeRegular
                            color: Theme.text
                            selectionColor: Theme.accentFill
                            selectedTextColor: Theme.accentOn
                            selectByMouse: true

                            onAccepted: password.send()
                            Keys.onEscapePressed: {
                                root.expanded = ""
                                root.forceActiveFocus()
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: password.text === ""
                                text: Tr.t("Password")
                                font: password.font
                                color: Theme.textMuted
                            }
                        }
                    }

                    RoundButton {
                        id: connect

                        anchors.right: parent.right
                        anchors.rightMargin: Theme.panelGap + 1
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "arrowright"
                        active: password.text !== ""
                        ground: Theme.surfaceHoverIn(QsWindow.window)
                        onClicked: password.send()
                    }
                }
            }
        }
    }
}
