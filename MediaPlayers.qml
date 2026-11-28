import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

ScrollView {
  id: root

  property var players: []
  property var streams: []
  property var strings
  property bool streamsUnavailable: false
  property color cardFill: "transparent"
  property real maxHeight: 300

  visible: repeater.count > 0 || streamRepeater.count > 0 || streamsUnavailable
  implicitHeight: Math.min(cards.implicitHeight, Math.max(0, maxHeight))
  contentWidth: availableWidth
  contentHeight: cards.implicitHeight
  clip: true
  ScrollBar.vertical.policy: ScrollBar.AsNeeded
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
            spacing: Style.space(2)
            Text {
              Layout.fillWidth: true
              visible: modelData.application !== ""
              textFormat: Text.PlainText
              text: modelData.application
              color: Commons.Color.foreground
              opacity: 0.7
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
              wrapMode: Text.WordWrap
              maximumLineCount: 2
              elide: Text.ElideRight
            }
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
  }
}
