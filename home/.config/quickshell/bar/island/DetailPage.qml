// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   D E T A I L   P A G E                                                  │
// │   a page the control centre opens into · its header over its sections    │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick
import QtQuick.Layouts

import "../../theme"

// Sections one under the other, scrolled when the page is taller than it was
// declared (`AudioService.panelTallest`). The way back and the page's name go
// over them only when it was opened from the control centre: from the bar the
// piece pressed says what it is. `Theme.detailLead` is what that line takes.
ColumnLayout {
    id: root

    property string title: ""
    property string detail: ""
    property bool backable: true
    default property alias sections: column.data

    signal back()

    spacing: 0

    DetailHeading {
        id: heading

        title: root.title
        detail: root.detail
        visible: root.backable
        Layout.bottomMargin: Theme.detailGap
        onBack: root.back()
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: column.height
        interactive: contentHeight > height + 1
        boundsBehavior: Flickable.StopAtBounds
        clip: contentHeight > height + 1

        Column {
            id: column

            width: parent.width
        }
    }
}
