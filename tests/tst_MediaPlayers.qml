import QtQuick
import QtTest
import ".."

TestCase {
  name: "MediaPlayers"
  when: windowShown
  visible: true
  width: 400
  height: 500

  Component {
    id: playersComponent
    MediaPlayers {
      width: 360
      height: implicitHeight
      maxHeight: 500
    }
  }

  SignalSpy { id: muteSpy; signalName: "streamMuteRequested" }

  function visibleCards(cards) {
    return Array.prototype.filter.call(cards.visibleChildren, function(child) {
      return child.player !== undefined
    })
  }

  function test_multiple_players_and_overflow() {
    var view = createTemporaryObject(playersComponent, this)
    verify(view !== null)
    view.players = [
      { dbusName: "first", identity: "First", trackTitle: "Track one", canGoPrevious: true, canTogglePlaying: true, canGoNext: true },
      { dbusName: "second", identity: "Second", trackTitle: "Track two", canGoPrevious: true, canTogglePlaying: true, canGoNext: true }
    ]
    var cards = findChild(view, "mediaCards")
    tryVerify(function() { return visibleCards(cards).length === 2 })
    verify(view.visible)
    tryVerify(function() { return view.contentHeight > visibleCards(cards)[0].implicitHeight })
    verify(view.implicitHeight === view.contentHeight)

    view.maxHeight = 75
    tryCompare(view, "implicitHeight", 75)
    verify(view.contentHeight > view.implicitHeight)

    view.players = [
      { dbusName: "first", trackTitle: "One", canGoPrevious: false, canTogglePlaying: false, canGoNext: false },
      { dbusName: "second", identity: "Untitled player", isPlaying: true, canGoPrevious: false, canTogglePlaying: false, canGoNext: false },
      { dbusName: "third", trackTitle: "Three", canGoPrevious: false, canTogglePlaying: false, canGoNext: false },
      { dbusName: "fourth", trackTitle: "Four", canGoPrevious: false, canTogglePlaying: false, canGoNext: false }
    ]
    tryVerify(function() { return visibleCards(cards).length === 4 })
    view.contentItem.contentY = view.contentHeight - view.height
    verify(view.contentItem.contentY > 0)

    view.players = [
      { dbusName: "first", identity: "First", trackArtist: "Artist only", canGoPrevious: false, canTogglePlaying: true, canGoNext: false },
      { dbusName: "org.mpris.MediaPlayer2.playerctld", trackTitle: "Proxy", canGoPrevious: false, canTogglePlaying: false, canGoNext: false }
    ]
    tryVerify(function() { return visibleCards(cards).length === 1 })
    compare(visibleCards(cards)[0].artist, "Artist only")
  }

  function test_multiple_active_streams_are_listed() {
    var view = createTemporaryObject(playersComponent, this)
    view.strings = { t: function(key) {
      return key === "media.streamControlsUnavailable" ? "%1 - unavailable" : key
    } }
    view.streams = [
      { id: 1, muted: false, playing: true, application: "Zen", title: "Video one" },
      { id: 2, muted: true, playing: false, application: "Zen", title: "Video two" }
    ]
    tryVerify(function() { return view.visible && view.contentHeight > 0 })
    var cards = findChild(view, "mediaCards")
    tryVerify(function() {
      return cards.visibleChildren.filter(function(child) {
        return child.modelData !== undefined
      }).length === 2
    })
    muteSpy.target = view
    var rows = cards.visibleChildren.filter(function(child) { return child.modelData !== undefined })
    verify(!findChild(rows[0], "playButton").enabled)
    verify(!findChild(rows[0], "previousButton").enabled)
    verify(!findChild(rows[0], "nextButton").enabled)
    verify(findChild(rows[0], "playerMuteButton").enabled)
    wait(50)
    mouseClick(findChild(rows[0], "playerMuteButton"))
    compare(muteSpy.count, 1)
    compare(muteSpy.signalArguments[0][0], 1)
    compare(muteSpy.signalArguments[0][1], true)
    mouseClick(findChild(rows[1], "playerMuteButton"))
    compare(muteSpy.count, 2)
    compare(muteSpy.signalArguments[1][0], 2)
    compare(muteSpy.signalArguments[1][1], false)
  }

  function test_player_mute_targets_matching_stream() {
    var view = createTemporaryObject(playersComponent, this)
    view.strings = { t: function(key) { return key } }
    view.players = [{ identity: "Mozilla Zen", trackTitle: "Example video",
      canGoPrevious: false, canTogglePlaying: false, canGoNext: false }]
    view.streams = [{ id: 7, muted: false, playing: true,
      application: "Zen", title: "Example video - YouTube" }]
    var cards = findChild(view, "mediaCards")
    tryVerify(function() { return visibleCards(cards).length === 1 })
    compare(visibleCards(cards)[0].stream.id, 7)
    var button = findChild(visibleCards(cards)[0], "playerMuteButton")
    tryCompare(button, "enabled", true)
    muteSpy.clear()
    muteSpy.target = view
    verify(button.visible)
    verify(button.width > 0 && button.height > 0)
    wait(50)
    mouseClick(button)
    compare(muteSpy.count, 1)
    compare(muteSpy.signalArguments[0][0], 7)
    compare(muteSpy.signalArguments[0][1], true)
    view.streams = []
    tryCompare(button, "enabled", false)
  }

  function test_compact_card_keeps_artwork_and_color() {
    var view = createTemporaryObject(playersComponent, this)
    view.players = [{ identity: "Player", trackTitle: "Example track", trackArtist: "Artist",
      trackArtUrl: Qt.resolvedUrl("fixtures/media-art.svg"),
      canGoPrevious: true, canTogglePlaying: true, canGoNext: true }]
    var cards = findChild(view, "mediaCards")
    tryVerify(function() { return visibleCards(cards).length === 1 })
    var card = visibleCards(cards)[0]
    tryVerify(function() { return card.hasArt })
    tryVerify(function() { return card.tint.b > card.tint.r * 2 })
    verify(card.implicitHeight <= 105)
    verify(findChild(card, "playButton").enabled)
  }
}
