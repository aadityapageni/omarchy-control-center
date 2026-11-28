import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "ControlCenterModel.js" as Model

ScrollView {
  id: root

  property var players: []
  property var streams: []
  property var strings
  property bool streamsUnavailable: false
  property string streamActionError: ""
  property bool streamMuteBusy: false
  property color cardFill: "transparent"
  property real maxHeight: 300

  signal streamMuteRequested(int id, bool muted)

  visible: repeater.count > 0 || streamRepeater.count > 0 || streamsUnavailable
    || streamActionError !== ""
  implicitHeight: Math.min(cards.implicitHeight, Math.max(0, maxHeight))
  contentWidth: availableWidth
  contentHeight: cards.implicitHeight
  clip: true
  ScrollBar.vertical: ScrollBar {
    policy: ScrollBar.AsNeeded
    active: true
  }
  ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

  ColumnLayout {
    id: cards
    objectName: "mediaCards"
    width: root.availableWidth
    spacing: Style.space(8)

    Repeater {
      id: repeater
      model: root.players

      MediaCard {
        required property var modelData
        Layout.fillWidth: true
        player: modelData
        baseFill: root.cardFill
        stream: Model.streamForPlayer(modelData, root.streams)
        strings: root.strings
        streamMuteBusy: root.streamMuteBusy
        onStreamMuteRequested: function(id, muted) { root.streamMuteRequested(id, muted) }
      }
    }

    Text {
      Layout.fillWidth: true
      visible: streamRepeater.count > 0
      textFormat: Text.PlainText
      text: root.strings ? root.strings.t("media.activeStreams") : ""
      color: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: true
    }

    Repeater {
      id: streamRepeater
      model: root.streams

      Rectangle {
        required property var modelData
        Layout.fillWidth: true
        implicitHeight: streamContent.implicitHeight + Style.space(20)
        radius: Math.max(Style.cornerRadius, Style.space(14))
        color: root.cardFill

        RowLayout {
          id: streamContent
          anchors.fill: parent
          anchors.margins: Style.space(10)
          spacing: Style.space(10)

          Text {
            textFormat: Text.PlainText
            text: "\uf001"
            color: Commons.Color.accent
            font.family: "CaskaydiaMono Nerd Font"
            font.pixelSize: Style.space(18)
          }

          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: Style.space(2)
            Text {
              Layout.fillWidth: true
              visible: modelData.application !== ""
              textFormat: Text.PlainText
              text: modelData.application
              color: Commons.Color.foreground
              opacity: 0.85
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideRight
            }
            Text {
              Layout.fillWidth: true
              textFormat: Text.PlainText
              text: modelData.title
              color: Commons.Color.foreground
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              wrapMode: Text.Wrap
              maximumLineCount: 2
              elide: Text.ElideRight
            }
            Text {
              Layout.fillWidth: true
              textFormat: Text.PlainText
              text: root.strings ? root.strings.t(modelData.playing
                ? "media.playing" : "media.paused") : ""
              color: Commons.Color.foreground
              opacity: 0.85
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }

          IconButton {
            objectName: "streamMuteButton"
            glyph: modelData.muted ? "\uf6a9" : "\uf028"
            enabled: !root.streamMuteBusy
            Accessible.name: root.strings ? root.strings.t(modelData.muted
              ? "audio.unmute" : "audio.mute") + ": " + modelData.title : modelData.title
            onClicked: root.streamMuteRequested(modelData.id, !modelData.muted)
          }
        }
      }
    }

    Text {
      Layout.fillWidth: true
      visible: root.streamsUnavailable
      textFormat: Text.PlainText
      text: root.strings ? root.strings.t("media.streamsUnavailable") : ""
      color: Commons.Color.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      wrapMode: Text.WordWrap
    }

    Text {
      Layout.fillWidth: true
      visible: root.streamActionError !== ""
      textFormat: Text.PlainText
      text: root.streamActionError
      color: Commons.Color.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      wrapMode: Text.WordWrap
    }
  }
}
