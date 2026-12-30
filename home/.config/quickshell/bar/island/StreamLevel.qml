// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   S T R E A M   L E V E L                                                │
// │   one application's sound · its level, its icon to mute it               │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../../theme"
import "../../services"
import "../../components"

// A stream playing or recording (`AudioService.streams`, `captures`).
SliderRow {
    id: root

    required property var modelData

    width: parent ? parent.width : 0
    height: Theme.centreLevel
    icon: "music"
    picture: AudioService.streamIcon(root.modelData)
    label: AudioService.streamName(root.modelData)
    value: root.modelData.audio ? Math.round(root.modelData.audio.volume * 100) : 0
    dimmed: root.modelData.audio ? root.modelData.audio.muted : false
    onMoved: value => AudioService.setStreamVolume(root.modelData, value)
    iconActs: true
    dimmedText: Tr.t("Muted")
    onIconClicked: AudioService.toggleStreamMute(root.modelData)
}
