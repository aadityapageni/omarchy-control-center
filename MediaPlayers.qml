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

    Repeater {
      id: streamRepeater
      model: Model.unmatchedAudioStreams(root.players, root.streams)

      MediaCard {
        required property var modelData
        Layout.fillWidth: true
        baseFill: root.cardFill
        stream: modelData
        strings: root.strings
        streamMuteBusy: root.streamMuteBusy
        onStreamMuteRequested: function(id, muted) { root.streamMuteRequested(id, muted) }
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
