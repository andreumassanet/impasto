// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   C A P T U R E   B A R                                                  │
// │   capture options · region, kind and action                              │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

import QtQuick

import "../theme"
import "../services"
import "../components"

// Capture options: the shape, the kind, and where the result goes (or, for a
// recording, whether it includes audio). Drawn in the island's black at the
// bottom of the screen, as glyphs, each named on hover.
Rectangle {
    id: root

    readonly property int padding: 8
    readonly property int groupHeight: Theme.controlHeight
    readonly property int glyphSize: Theme.iconMedium
    readonly property int tipGap: (root.height - root.groupHeight) / 2 + 8

    implicitWidth: row.implicitWidth + 2 * root.padding
    implicitHeight: root.groupHeight + 2 * root.padding
    radius: height / 2
    color: Theme.island

    // The bar takes its own presses; without this, a click on a segment starts
    // a selection underneath it.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => mouse.accepted = true
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Theme.panelGap

        SegmentedControl {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: root.groupHeight
            onCard: false
            tipGap: root.tipGap
            iconSize: root.glyphSize
            options: [
                { id: "region", label: Tr.t("Region"), icon: "region" },
                { id: "window", label: Tr.t("Window"), icon: "window" },
                { id: "screen", label: Tr.t("Screen"), icon: "monitor" }
            ]
            current: CaptureService.shape
            onSelected: id => CaptureService.setShape(id)
        }

        SegmentedControl {
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: root.groupHeight
            onCard: false
            tipGap: root.tipGap
            iconSize: root.glyphSize
            options: [
                { id: "photo", label: Tr.t("Photo"), icon: "camera" },
                { id: "video", label: Tr.t("Video"), icon: "video" }
            ]
            current: CaptureService.kind
            onSelected: id => CaptureService.setKind(id)
        }

        // Third group: where a screenshot goes, or whether a recording captures
        // audio. One slot for both, so the bar keeps its shape.
        SegmentedControl {
            anchors.verticalCenter: parent.verticalCenter
            visible: CaptureService.kind === "photo"
            implicitHeight: root.groupHeight
            onCard: false
            tipGap: root.tipGap
            iconSize: root.glyphSize
            // Destinations whose tool is missing are hidden rather than
            // disabled.
            options: [
                { id: "file", label: Tr.t("Save"), icon: "save" },
                { id: "clipboard", label: Tr.t("Copy"), icon: "copy" }
            ].concat(CaptureService.offers("editor")
                    ? [{ id: "editor", label: Tr.t("Annotate"), icon: "pencil" }] : [])
             .concat(CaptureService.offers("text")
                    ? [{ id: "text", label: Tr.t("Read text"), icon: "scan" }] : [])
            current: CaptureService.to
            onSelected: id => CaptureService.to = id
        }

        // System audio (the monitor source), not the microphone. Hidden when
        // there is no monitor source.
        SegmentedControl {
            anchors.verticalCenter: parent.verticalCenter
            visible: CaptureService.kind === "video" && RecorderService.canAudio
            implicitHeight: root.groupHeight
            onCard: false
            tipGap: root.tipGap
            iconSize: root.glyphSize
            options: [
                { id: "mute", label: Tr.t("No sound"), icon: "󰖁" },
                { id: "sound", label: Tr.t("Sound"), icon: "volume" }
            ]
            current: SettingsService.recorderAudio ? "sound" : "mute"
            onSelected: id => SettingsService.set("recorderAudio", id === "sound")
        }
    }
}
