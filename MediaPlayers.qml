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
  readonly property var mediaCards: Model.mediaCards(players, streams)

  signal streamMuteRequested(int id, bool muted)

  visible: repeater.count > 0 || streamsUnavailable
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
    width: root.availableWidth
    spacing: Style.space(8)

    Flickable {
      id: mediaRow
      objectName: "mediaRow"
      Layout.fillWidth: true
      visible: repeater.count > 0
      implicitHeight: grid.implicitHeight + (root.mediaCards.length > 2 ? Style.space(8) : 0)
      contentWidth: grid.width
      contentHeight: height
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.HorizontalFlick
      clip: true

      ScrollBar.horizontal: ScrollBar {
        policy: ScrollBar.AsNeeded
        active: true
      }

      RowLayout {
        id: grid
        objectName: "mediaCards"
        readonly property real cardWidth: root.mediaCards.length > 1
          ? Math.max(0, (mediaRow.width - spacing) / 2) : mediaRow.width
        width: Math.max(mediaRow.width,
          root.mediaCards.length * cardWidth + Math.max(0, root.mediaCards.length - 1) * spacing)
        spacing: Style.space(8)

        Repeater {
          id: repeater
          model: root.mediaCards

          MediaCard {
            required property var modelData
            Layout.preferredWidth: grid.cardWidth
            Layout.fillWidth: true
            Layout.fillHeight: true
            player: modelData.player
            baseFill: root.cardFill
            stream: modelData.stream
            strings: root.strings
            streamMuteBusy: root.streamMuteBusy
            onStreamMuteRequested: function(id, muted) { root.streamMuteRequested(id, muted) }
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
