import QtQuick
import QtQuick.Layouts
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
    }
  }

  Component {
    id: browserPlayer
    QtObject {
      property string identity: "Zen"
      property string trackTitle: ""
      property bool isPlaying: false
      property bool canGoPrevious: false
      property bool canTogglePlaying: true
      property bool canGoNext: false
    }
  }

  Component {
    id: drawerLayoutComponent
    ColumnLayout {
      width: 360
      height: 500
      MediaPlayers {
        objectName: "drawerMedia"
        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight
      }
      ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
      }
    }
  }

  SignalSpy { id: muteSpy; signalName: "streamMuteRequested" }

  function visibleCards(cards) {
    return Array.prototype.filter.call(cards.visibleChildren, function(child) {
      return child.player !== undefined
    })
  }

  function test_drawer_does_not_stretch_media_cards() {
    var drawer = createTemporaryObject(drawerLayoutComponent, this)
    var view = findChild(drawer, "drawerMedia")
    var cards = findChild(view, "mediaCards")
    wait(50)
    view.players = [
      { identity: "First", trackTitle: "Track", isPlaying: true,
        canGoPrevious: false, canTogglePlaying: true, canGoNext: false },
      { identity: "Second", trackTitle: "Song", trackArtist: "Artist", isPlaying: true,
        canGoPrevious: false, canTogglePlaying: true, canGoNext: false }
    ]
    tryVerify(function() { return visibleCards(cards).length === 2 })
    var rows = visibleCards(cards)
    tryVerify(function() {
      return rows[0].height > 0 && rows[0].width > 0 && rows[1].x > rows[0].x
        && rows[0].height === rows[1].height && view.height === view.implicitHeight
    })
    verify(rows[0].height <= 120, "Media card is stretched to " + rows[0].height + " pixels")
    compare(rows[0].height, rows[1].height)
    var compactHeight = rows[0].height
    drawer.height = 900
    wait(50)
    compare(rows[0].height, compactHeight)
    compare(rows[0].height, rows[1].height)
  }

  function test_multiple_players_fit_in_one_row() {
    var view = createTemporaryObject(playersComponent, this)
    verify(view !== null)
    view.players = [
      { dbusName: "first", identity: "First", trackTitle: "Track one", canGoPrevious: true, canTogglePlaying: true, canGoNext: true },
      { dbusName: "second", identity: "Second", trackTitle: "Track two", trackArtist: "Artist",
        canGoPrevious: true, canTogglePlaying: true, canGoNext: true }
    ]
    var cards = findChild(view, "mediaCards")
    tryVerify(function() { return visibleCards(cards).length === 2 })
    verify(view.visible)
    tryVerify(function() { return visibleCards(cards)[0].width > 0 && visibleCards(cards)[1].x > visibleCards(cards)[0].x })
    compare(visibleCards(cards)[0].y, visibleCards(cards)[1].y)
    compare(visibleCards(cards)[0].height, visibleCards(cards)[1].height)
    var firstPlay = findChild(visibleCards(cards)[0], "playButton")
    var secondPlay = findChild(visibleCards(cards)[1], "playButton")
    compare(firstPlay.mapToItem(cards, 0, 0).y, secondPlay.mapToItem(cards, 0, 0).y)
    verify(visibleCards(cards)[0].x + visibleCards(cards)[0].width <= visibleCards(cards)[1].x)
    var lastButton = findChild(visibleCards(cards)[0], "playerMuteButton")
    verify(lastButton.mapToItem(visibleCards(cards)[0], lastButton.width, 0).x <= visibleCards(cards)[0].width)
    view.players = [
      { dbusName: "first", trackTitle: "One", canGoPrevious: false, canTogglePlaying: false, canGoNext: false },
      { dbusName: "second", identity: "Untitled player", isPlaying: true, canGoPrevious: false, canTogglePlaying: false, canGoNext: false },
      { dbusName: "third", trackTitle: "Three", isPlaying: true, canGoPrevious: false, canTogglePlaying: false, canGoNext: false },
      { dbusName: "fourth", trackTitle: "Four", canGoPrevious: false, canTogglePlaying: false, canGoNext: false }
    ]
    tryVerify(function() {
      return visibleCards(cards).length === 2
        && visibleCards(cards)[0].player.dbusName === "second"
        && visibleCards(cards)[1].player.dbusName === "third"
    })
    var allCards = visibleCards(cards)
    compare(allCards[0].y, allCards[1].y)
    verify(allCards[1].x + allCards[1].width <= cards.width + 0.01)
    verify(findChild(view, "mediaRow") === null)

    view.players = [
      { dbusName: "first", identity: "First", trackArtist: "Artist only", canGoPrevious: false, canTogglePlaying: true, canGoNext: false },
      { dbusName: "org.mpris.MediaPlayer2.playerctld", trackTitle: "Proxy", canGoPrevious: false, canTogglePlaying: false, canGoNext: false }
    ]
    tryVerify(function() { return visibleCards(cards).length === 1 })
    compare(visibleCards(cards)[0].artist, "Artist only")
  }

  function test_visible_players_follow_playback() {
    var view = createTemporaryObject(playersComponent, this)
    var first = createTemporaryObject(browserPlayer, this, { identity: "First", trackTitle: "One" })
    var second = createTemporaryObject(browserPlayer, this, { identity: "Second", trackTitle: "Two", isPlaying: true })
    var third = createTemporaryObject(browserPlayer, this, { identity: "Third", trackTitle: "Three", isPlaying: true })
    view.players = [first, second, third]
    var cards = findChild(view, "mediaCards")
    tryVerify(function() {
      return visibleCards(cards).length === 2 && visibleCards(cards)[1].player === third
    })
    first.isPlaying = true
    third.isPlaying = false
    tryVerify(function() {
      return visibleCards(cards).length === 2
        && visibleCards(cards)[0].player === first && visibleCards(cards)[1].player === second
    })
  }

  function test_browser_streams_are_consolidated() {
    var view = createTemporaryObject(playersComponent, this)
    view.strings = { t: function(key) {
      return key === "media.streamControlsUnavailable" ? "%1 - unavailable" : key
    } }
    view.streams = [
      { id: 1, muted: false, playing: true, application: "Zen", title: "Video one" },
      { id: 2, muted: true, playing: false, application: "Zen", title: "Video two" },
      { id: 3, muted: true, playing: true, application: "Spotify", title: "Song" }
    ]
    tryVerify(function() { return view.visible && view.implicitHeight > 0 })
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
    compare(muteSpy.signalArguments[1][0], 3)
    compare(muteSpy.signalArguments[1][1], false)
  }

  function test_browser_selection_updates_with_playback() {
    var view = createTemporaryObject(playersComponent, this)
    var first = createTemporaryObject(browserPlayer, this, { trackTitle: "First", isPlaying: true })
    var second = createTemporaryObject(browserPlayer, this, { trackTitle: "Second" })
    view.players = [first, second]
    var cards = findChild(view, "mediaCards")
    tryVerify(function() { return visibleCards(cards).length === 1 && visibleCards(cards)[0].title === "First" })
    first.isPlaying = false
    second.isPlaying = true
    tryVerify(function() { return visibleCards(cards).length === 1 && visibleCards(cards)[0].title === "Second" })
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
    tryVerify(function() {
      var current = visibleCards(cards)
      return current.length === 1 && !findChild(current[0], "playerMuteButton").enabled
    })
  }

  function test_compact_card_keeps_artwork_and_color() {
    var view = createTemporaryObject(playersComponent, this)
    var artUrl = Qt.resolvedUrl("fixtures/media-art.svg")
    view.players = [{ identity: "Player", trackTitle: "Example track", trackArtist: "Artist",
      trackArtUrl: artUrl,
      canGoPrevious: true, canTogglePlaying: true, canGoNext: true }]
    var cards = findChild(view, "mediaCards")
    tryVerify(function() { return visibleCards(cards).length === 1 })
    var card = visibleCards(cards)[0]
    tryVerify(function() { return card.hasArt })
    tryVerify(function() { return card.tint.b > card.tint.r * 2 })
    verify(card.implicitHeight <= 105)
    verify(findChild(card, "playButton").enabled)

    // Reusing the same persistent slot with the same art URL after clearing should restore the tint.
    view.players = []
    tryVerify(function() { return visibleCards(cards).length === 0 })
    view.players = [{ identity: "Player", trackTitle: "Example track", trackArtist: "Artist",
      trackArtUrl: artUrl,
      canGoPrevious: true, canTogglePlaying: true, canGoNext: true }]
    tryVerify(function() { return visibleCards(cards).length === 1 })
    compare(visibleCards(cards)[0], card)
    tryVerify(function() { return card.tint.b > card.tint.r * 2 })
  }

  function test_persistent_slots_keep_equal_widths_on_updates() {
    var view = createTemporaryObject(playersComponent, this)
    var cards = findChild(view, "mediaCards")
    view.players = [
      { dbusName: "a", identity: "Mozilla Zen",
        trackTitle: "A very long track title that should wrap without stealing width",
        isPlaying: true, canGoPrevious: true, canTogglePlaying: true, canGoNext: true },
      { dbusName: "b", identity: "Aeri", trackTitle: "Hi",
        isPlaying: true, canGoPrevious: true, canTogglePlaying: true, canGoNext: true }
    ]
    tryVerify(function() { return visibleCards(cards).length === 2 })
    var initial = visibleCards(cards)
    tryVerify(function() {
      return initial[0].width > 0 && Math.abs(initial[0].width - initial[1].width) < 1
    })
    view.players = [
      { dbusName: "b", identity: "Aeri", trackTitle: "Yellow", trackArtist: "Coldplay",
        isPlaying: true, canGoPrevious: true, canTogglePlaying: true, canGoNext: true },
      { dbusName: "c", identity: "Spotify", trackTitle: "Other",
        isPlaying: false, canGoPrevious: true, canTogglePlaying: true, canGoNext: true }
    ]
    tryVerify(function() { return visibleCards(cards)[0].title === "Yellow" })
    var updated = visibleCards(cards)
    compare(updated[0], initial[0])
    compare(updated[1], initial[1])
    tryVerify(function() { return Math.abs(updated[0].width - updated[1].width) < 1 })
  }
}
