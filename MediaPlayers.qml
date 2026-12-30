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

  visible: root.mediaCards.length > 0 || streamsUnavailable
    || streamActionError !== ""
  spacing: Style.space(8)

  component CardSlot: MediaCard {
    required property int slotIndex
    readonly property var modelData: slotIndex < root.mediaCards.length
      ? root.mediaCards[slotIndex] : null

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumWidth: 0
    Layout.preferredWidth: 1
    player: modelData ? modelData.player : null
    baseFill: root.cardFill
    stream: modelData ? modelData.stream : null
    strings: root.strings
    streamMuteBusy: root.streamMuteBusy
    onStreamMuteRequested: function(id, muted) { root.streamMuteRequested(id, muted) }
  }

  RowLayout {
    id: grid
    objectName: "mediaCards"
    visible: root.mediaCards.length > 0
    Layout.fillWidth: true
    Layout.fillHeight: false
    spacing: Style.space(8)

    CardSlot { slotIndex: 0 }
    CardSlot { slotIndex: 1 }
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
