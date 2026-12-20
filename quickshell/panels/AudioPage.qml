// Output volume, microphone and one slider per app playing audio. Event-driven (PipeWire).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.theme

ColumnLayout {
    id: page

    spacing: Theme.sm

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [page.sink, page.source] }

    // app playback streams; volume, mute and names are valid only while tracked
    readonly property var streams: Pipewire.nodes.values.filter(
        n => (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream)
    PwObjectTracker { objects: page.streams }

    PanelHeader { title: "Sound" }

    PanelSlider {
        value: page.sink?.audio?.volume ?? 0
        glyph: page.sink?.audio?.muted ? Icons.volMute : Icons.volHigh
        glyphColor: page.sink?.audio?.muted ? Theme.textMuted : Theme.text
        onMoved: v => { if (page.sink?.audio) page.sink.audio.volume = v; }
        onCommitted: v => { if (page.sink?.audio) page.sink.audio.volume = v; }
        onGlyphClicked: { if (page.sink?.audio) page.sink.audio.muted = !page.sink.audio.muted; }
    }

    PanelSlider {
        visible: page.source !== null
        value: page.source?.audio?.volume ?? 0
        glyph: page.source?.audio?.muted ? Icons.micOff : Icons.mic
        glyphColor: page.source?.audio?.muted ? Theme.textMuted : Theme.text
        onMoved: v => { if (page.source?.audio) page.source.audio.volume = v; }
        onCommitted: v => { if (page.source?.audio) page.source.audio.volume = v; }
        onGlyphClicked: { if (page.source?.audio) page.source.audio.muted = !page.source.audio.muted; }
    }

    Text {
        Layout.fillWidth: true
        text: page.sink?.description ?? "No output device"
        elide: Text.ElideRight
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    Text {
        Layout.topMargin: Theme.sm
        text: "Apps"
        color: Theme.text
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSize
        font.weight: Theme.weightSemibold
    }

    Text {
        visible: page.streams.length === 0
        text: "Nothing is playing"
        color: Theme.textMuted
        font.family: Theme.fontUi
        font.pixelSize: Theme.fontSmall
    }

    ListView {
        id: list
        Layout.fillWidth: true
        implicitHeight: Math.min(contentHeight, 10 * Theme.row)   // about five apps, then scroll
        visible: count > 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        spacing: Theme.xs
        // ScriptModel keeps the other rows (and a drag) when a stream comes or goes
        model: ScriptModel { values: page.streams }

        delegate: ColumnLayout {
            id: app
            required property PwNode modelData
            readonly property PwNodeAudio audio: modelData?.audio ?? null
            readonly property string appName: modelData?.properties["application.name"]
                || modelData?.properties["application.process.binary"]
                || modelData?.description || modelData?.name || ""
            readonly property string mediaName: modelData?.properties["media.name"] ?? ""

            width: ListView.view.width
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: app.mediaName && app.mediaName !== app.appName
                      ? app.appName + " · " + app.mediaName : app.appName
                textFormat: Text.PlainText   // titles come from apps and web pages
                elide: Text.ElideRight
                color: Theme.textMuted
                font.family: Theme.fontUi
                font.pixelSize: Theme.fontSmall
            }

            PanelSlider {
                value: app.audio?.volume ?? 0
                glyph: app.audio?.muted ? Icons.volMute : Icons.volHigh
                glyphColor: app.audio?.muted ? Theme.textMuted : Theme.text
                onMoved: v => { if (app.audio) app.audio.volume = v; }
                onCommitted: v => { if (app.audio) app.audio.volume = v; }
                onGlyphClicked: { if (app.audio) app.audio.muted = !app.audio.muted; }
            }
        }
    }
}
