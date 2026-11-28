import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Commons
import qs.Ui

Item {
  id: root

  property string title: ""
  property string status: ""
  property string symbol: ""
  property bool active: false
  property bool showArrow: false
  property bool toggleEnabled: true
  property bool arrowEnabled: true

  implicitWidth: Style.space(120)
  implicitHeight: Style.space(56)

  signal clicked()
  signal arrowClicked()

  readonly property bool pressed: toggleButton.down || arrowButton.down
  readonly property bool hovered: toggleButton.hovered || arrowButton.hovered
  readonly property bool focused: toggleButton.activeFocus || arrowButton.activeFocus

  BorderSurface {
    anchors.fill: parent
    color: root.active
      ? (root.pressed ? Qt.darker(Commons.Color.accent, 1.12) : Commons.Color.accent)
      : root.focused
        ? Style.focusFillFor(Commons.Color.foreground, Commons.Color.accent)
        : root.pressed
          ? Style.pressedFillFor(Commons.Color.foreground, Commons.Color.accent)
          : root.hovered
            ? Style.hoverFillFor(Commons.Color.foreground, Commons.Color.accent)
            : Style.normalFillFor(Commons.Color.foreground, Commons.Color.accent)
    radius: Style.cornerRadius
    borderSpec: root.focused
      ? Border.controlSpec("focus", Commons.Color.foreground, Commons.Color.accent)
      : Border.none()

    Behavior on color {
      ColorAnimation { duration: Style.duration(120) }
    }
  }

  RowLayout {
    anchors.fill: parent
    spacing: 0

    Controls.Button {
      id: toggleButton
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumWidth: 0
      padding: Style.space(9)
      hoverEnabled: true
      enabled: root.enabled && root.toggleEnabled
      background: null

      contentItem: RowLayout {
        spacing: Style.space(7)

        Text {
          Layout.alignment: Qt.AlignVCenter
          textFormat: Text.PlainText
          text: root.symbol
          color: root.active ? Commons.Color.background
            : Commons.Color.foreground
          opacity: toggleButton.enabled || root.active ? 1 : 0.58
          Layout.preferredWidth: Style.space(30)
          horizontalAlignment: Text.AlignHCenter
          font.family: "CaskaydiaMono Nerd Font"
          font.pixelSize: Style.space(24)
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: Style.space(3)

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.title
            color: root.active ? Commons.Color.background : Commons.Color.foreground
            opacity: toggleButton.enabled || root.active ? 1 : 0.68
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
            elide: Text.ElideRight
          }

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: root.status
            color: root.active ? Commons.Color.background : Commons.Color.foreground
            opacity: root.active ? 0.78 : 0.68
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
          }
        }
      }

      onClicked: root.clicked()
    }

    Rectangle {
      visible: root.showArrow
      Layout.fillHeight: true
      Layout.preferredWidth: Math.max(1, Style.space(1))
      Layout.topMargin: Style.space(12)
      Layout.bottomMargin: Style.space(12)
      color: root.active ? Commons.Color.background : Commons.Color.muted
      opacity: root.active ? 0.45 : 0.35
    }

    Controls.Button {
      id: arrowButton
      visible: root.showArrow
      Layout.fillHeight: true
      Layout.preferredWidth: Style.space(44)
      Layout.minimumWidth: Style.space(44)
      padding: 0
      hoverEnabled: true
      enabled: root.enabled && root.arrowEnabled
      background: null

      contentItem: Text {
        textFormat: Text.PlainText
        text: Commons.I18n.rightToLeft ? "‹" : "›"
        color: root.active ? Commons.Color.background
          : Commons.Color.foreground
        opacity: arrowButton.enabled || root.active ? 0.9 : 0.5
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
      }

      onClicked: root.arrowClicked()
    }
  }
}
