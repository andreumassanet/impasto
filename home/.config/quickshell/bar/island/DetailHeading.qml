// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E T A I L   H E A D I N G                                            │
// │   a control-centre page's title · back, name and what it is set to       │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../theme"
import "../../components"

// The top of a page the control centre opens into: the way back, then the
// page's name and what it is set to now, or the strip between Wi-Fi and
// Bluetooth on those two.
RowLayout {
    id: root

    property string title: ""
    property string detail: ""
    // "wifi" or "bluetooth" for the strip.
    property string page: ""

    // Off when the page was opened from the bar, with nothing to go back to.
    property bool backable: true

    signal back()
    signal pageRequested(string panel)

    // For the page's own Keys handler (`ConnectivityTabs.handle`).
    function handle(event: var, activate: var): bool {
        return tabs.handle(event, activate)
    }

    Layout.fillWidth: true
    Layout.fillHeight: false
    Layout.preferredHeight: Theme.detailHeader
    spacing: 10

    RoundButton {
        visible: root.backable
        icon: "left"
        onClicked: root.back()
    }

    ConnectivityTabs {
        id: tabs

        visible: root.page !== ""
        page: root.page
        onPageRequested: panel => root.pageRequested(panel)
    }

    Text {
        id: name

        visible: root.page === ""
        Layout.leftMargin: 2
        textFormat: Text.PlainText
        text: root.title
        font.family: Theme.fontDisplay
        font.pixelSize: Theme.fontSizeTitle
        font.weight: Font.DemiBold
        color: Theme.text
    }

    Text {
        visible: root.page === ""
        Layout.fillWidth: true
        Layout.topMargin: 5
        Layout.leftMargin: 2
        textFormat: Text.PlainText
        text: root.detail
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
        color: Theme.textMuted
    }
}
