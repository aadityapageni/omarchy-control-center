import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Commons

Rectangle {
  id: root

  property var player: null
  property color baseFill: "transparent"
  property color tint: Commons.Color.accent
  property var stream: null
  property var strings
  property bool streamMuteBusy: false

  signal streamMuteRequested(int id, bool muted)

  readonly property string title: player ? String(player.trackTitle || "")
    : stream ? String(stream.title || "") : ""
  readonly property string artist: player ? String(player.trackArtist || "") : ""
  readonly property string identity: player ? String(player.identity || player.desktopEntry || "")
    : stream ? String(stream.application || "") : ""
  readonly property string artUrl: player ? String(player.trackArtUrl || "") : ""
  readonly property bool isProxy: !!player && String(player.dbusName || "").indexOf("playerctld") >= 0
  readonly property bool hasArt: artUrl !== "" && art.status === Image.Ready
  readonly property bool narrow: width < Style.space(240)

  visible: !isProxy && (player
    ? (title !== "" || artist !== "" || artUrl !== "" || player.isPlaying)
    : !!stream && title !== "")
  implicitHeight: content.implicitHeight + Style.space(16)
  radius: Math.max(Style.cornerRadius, Style.space(14))
  color: root.baseFill

  // Wash of the thumbnail's dominant color over the card.
  Rectangle {
    anchors.fill: parent
    radius: root.radius
    color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.4)
    Behavior on color { ColorAnimation { duration: Style.duration(250) } }
  }

  Canvas {
    id: sampler
    width: 16
    height: 16
    visible: false
    renderTarget: Canvas.Image
    property string loaded: ""

    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      if (loaded === "") return
      ctx.drawImage(loaded, 0, 0, width, height)
      var data = ctx.getImageData(0, 0, width, height).data
      var r = 0, g = 0, b = 0, weight = 0
      for (var i = 0; i < data.length; i += 4) {
        var max = Math.max(data[i], data[i + 1], data[i + 2])
        var min = Math.min(data[i], data[i + 1], data[i + 2])
        // Vivid pixels dominate so grey borders don't wash the color out.
        var w = 0.05 + (max - min) / 255
        r += data[i] * w
        g += data[i + 1] * w
        b += data[i + 2] * w
        weight += w
      }
      if (weight > 0) root.tint = Qt.rgba(r / weight / 255, g / weight / 255, b / weight / 255, 1)
    }

    onImageLoaded: requestPaint()
  }

  function sampleArt() {
    sampler.loaded = ""
    tint = Commons.Color.accent
    if (artUrl === "") return
    sampler.loaded = artUrl
    if (sampler.isImageLoaded(artUrl)) sampler.requestPaint()
    else sampler.loadImage(artUrl)
  }

  onArtUrlChanged: sampleArt()
  Component.onCompleted: sampleArt()

  RowLayout {
    id: content
    anchors.fill: parent
    anchors.margins: Style.space(8)
    spacing: Style.space(8)

    Item {
      Layout.preferredWidth: Style.space(root.narrow ? 36 : 56)
      Layout.preferredHeight: Style.space(root.narrow ? 36 : 56)
      Layout.alignment: Qt.AlignVCenter

      Rectangle {
        id: artMask
        anchors.fill: parent
        radius: Style.space(10)
        visible: false
        layer.enabled: true
      }

      Image {
        id: art
        anchors.fill: parent
        source: root.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        layer.enabled: true
      }

      MultiEffect {
        anchors.fill: parent
        source: art
        maskEnabled: true
        maskSource: artMask
        visible: root.hasArt
      }

      Rectangle {
        anchors.fill: parent
        radius: Style.space(10)
        visible: !root.hasArt
        color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g,
                       Commons.Color.foreground.b, 0.1)

        Text {
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: "\uf001"
          color: Commons.Color.foreground
          opacity: 0.7
          font.family: "CaskaydiaMono Nerd Font"
          font.pixelSize: Style.space(22)
        }
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumWidth: 0
      spacing: Style.space(2)

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.identity
        color: Commons.Color.foreground
        opacity: 0.85
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.title !== "" ? root.title : root.identity
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        visible: root.artist !== "" || (!root.player && !!root.stream)
        textFormat: Text.PlainText
        text: root.player ? root.artist : root.strings && root.stream
          ? root.strings.t("media.streamControlsUnavailable").arg(root.strings.t(
            root.stream.playing ? "media.playing" : "media.paused")) : ""
        color: Commons.Color.foreground
        opacity: 0.85
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }

      Item { Layout.fillHeight: true }

      RowLayout {
        spacing: Style.space(root.narrow ? 0 : 4)

        IconButton {
          objectName: "previousButton"
          implicitWidth: Style.space(root.narrow ? 22 : 28)
          implicitHeight: Style.space(root.narrow ? 26 : 28)
          glyph: "\uf048"
          enabled: !!root.player && root.player.canGoPrevious
          onClicked: root.player.previous()
        }

        IconButton {
          objectName: "playButton"
          implicitWidth: Style.space(root.narrow ? 22 : 28)
          implicitHeight: Style.space(root.narrow ? 26 : 28)
          glyph: root.player ? (root.player.isPlaying ? "\uf04c" : "\uf04b")
            : root.stream && root.stream.playing ? "\uf04c" : "\uf04b"
          enabled: !!root.player && root.player.canTogglePlaying
          onClicked: root.player.togglePlaying()
        }

        IconButton {
          objectName: "nextButton"
          implicitWidth: Style.space(root.narrow ? 22 : 28)
          implicitHeight: Style.space(root.narrow ? 26 : 28)
          glyph: "\uf051"
          enabled: !!root.player && root.player.canGoNext
          onClicked: root.player.next()
        }

        IconButton {
          objectName: "playerMuteButton"
          implicitWidth: Style.space(root.narrow ? 22 : 28)
          implicitHeight: Style.space(root.narrow ? 26 : 28)
          glyph: root.stream && root.stream.muted ? "\uf6a9" : "\uf028"
          enabled: !!root.stream && !root.streamMuteBusy
          Accessible.name: root.strings ? root.strings.t(root.stream
            ? (root.stream.muted ? "audio.unmute" : "audio.mute")
            : "media.muteUnavailable") + (root.stream ? ": " + root.title : "") : ""
          onClicked: root.streamMuteRequested(root.stream.id, !root.stream.muted)
        }
      }
    }
  }
}
