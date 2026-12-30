import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "ControlCenterModel.js" as Model

ColumnLayout {
  id: root

  Layout.fillHeight: false

  property var players: []
  property var streams: []
  property var strings
  property bool streamsUnavailable: false
  property string streamActionError: ""
  property bool streamMuteBusy: false
  property color cardFill: "transparent"
  readonly property var mediaCards: {
    var cards = Model.mediaCards(players, streams)
    if (cards.length <= 2) return cards
    return cards.filter(function(card) { return card.playing })
      .concat(cards.filter(function(card) { return !card.playing })).slice(0, 2)
  }

  signal streamMuteRequested(int id, bool muted)

  visible: repeater.count > 0 || streamsUnavailable
    || streamActionError !== ""
  spacing: Style.space(8)

  GridLayout {
    id: grid
    objectName: "mediaCards"
    Layout.fillWidth: true
    columns: root.mediaCards.length > 1 ? 2 : 1
    columnSpacing: Style.space(8)
    uniformCellWidths: true

    Repeater {
      id: repeater
      model: root.mediaCards

      MediaCard {
        required property var modelData
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        player: modelData.player
        baseFill: root.cardFill
        stream: modelData.stream
        strings: root.strings
        streamMuteBusy: root.streamMuteBusy
        onStreamMuteRequested: function(id, muted) { root.streamMuteRequested(id, muted) }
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
