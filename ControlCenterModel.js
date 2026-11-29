.pragma library

function nepaliDate(date) {
  if (!(date instanceof Date) || !isFinite(date.getTime())) return ""
  var months = [
    "232321110011", "232321110102", "223222101011", "223222101011",
    "223221110111", "232312110111", "132321110111"
  ]
  var names = ["बैशाख", "जेठ", "असार", "साउन", "भदौ", "असोज",
    "कात्तिक", "मंसिर", "पुस", "माघ", "फागुन", "चैत"]
  var days = Math.floor((Date.UTC(date.getFullYear(), date.getMonth(), date.getDate())
    - Date.UTC(2023, 3, 14)) / 86400000)
  if (days < 0) return ""
  for (var year = 0; year < months.length; year++) {
    for (var month = 0; month < 12; month++) {
      var length = 29 + Number(months[year].charAt(month))
      if (days < length) {
        function digits(value) {
          return String(value).replace(/[0-9]/g, function(digit) { return "०१२३४५६७८९".charAt(Number(digit)) })
        }
        return digits(2080 + year) + " " + names[month] + " " + digits(days + 1)
      }
      days -= length
    }
  }
  return ""
}

function uniqueMediaPlayers(players) {
  var rows = []
  var hasVlcInstance = false
  for (var i = 0; players && i < players.length; i++) {
    var player = players[i]
    if (!player) continue
    rows.push(player)
    if (/(^|\.)vlc\.instance\d+$/i.test(String(player.dbusName || "")))
      hasVlcInstance = true
  }
  return rows.filter(function(player) {
    return !(hasVlcInstance && /(^|\.)vlc$/i.test(String(player.dbusName || "")))
  })
}

function wifiSignalPercent(strength) {
  if (typeof strength !== "number" || !isFinite(strength)) return null
  return Math.round(Math.max(0, Math.min(1, strength)) * 100)
}

function sortedWifiNetworks(networks) {
  var rows = []
  for (var i = 0; networks && i < networks.length; i++) {
    var network = networks[i]
    var strength = network.signalStrength
    rows.push({
      network: network,
      strength: typeof strength === "number" && isFinite(strength)
        ? Math.max(0, Math.min(1, strength)) : -1,
      index: i
    })
  }
  rows.sort(function(a, b) { return b.strength - a.strength || a.index - b.index })
  return rows.map(function(row) { return row.network })
}

function notificationHistory(raw) {
  var text = String(raw || "")
  if (text.length > 900000) return null
  if (text.trim() === "") return []
  var history
  try { history = JSON.parse(text) } catch (error) { return null }
  if (!Array.isArray(history)) return null
  var rows = []
  for (var i = 0; i < history.length && rows.length < 100; i++) {
    var entry = history[i]
    if (!entry || typeof entry !== "object" || Array.isArray(entry)
        || typeof entry.key !== "string" || !/^[A-Za-z0-9_-]{1,120}$/.test(entry.key)
        || typeof entry.closed_ts !== "number" || !isFinite(entry.closed_ts)) continue
    rows.push({
      key: entry.key,
      app: String(entry.app || "").slice(0, 100),
      summary: String(entry.summary || "").slice(0, 180),
      body: String(entry.body || "").slice(0, 320),
      appIcon: String(entry.appIcon || "").slice(0, 200),
      glyph: String(entry.glyph || "").slice(0, 4),
      closed_ts: entry.closed_ts
    })
  }
  return rows
}

function clearedNotifications(raw) {
  if (typeof raw !== "string" || raw.length > 30000) return null
  var entries
  try { entries = JSON.parse(raw) } catch (error) { return null }
  if (!Array.isArray(entries) || entries.length > 100) return null
  for (var i = 0; i < entries.length; i++) {
    var entry = entries[i]
    if (!entry || typeof entry.key !== "string" || !/^[A-Za-z0-9_-]{1,120}$/.test(entry.key)
        || typeof entry.closed_ts !== "number" || !isFinite(entry.closed_ts)) return null
  }
  return entries
}

function visibleNotifications(rows, cleared) {
  return rows.filter(function(row) {
    return !cleared.some(function(entry) {
      return entry.key === row.key && entry.closed_ts === row.closed_ts
    })
  })
}

function connectedVpnName(profiles) {
  for (var i = 0; i < profiles.length; i++) {
    if (profiles[i].connected) return profiles[i].name
  }
  return ""
}

function monitorLayoutSnapshot(raw) {
  if (typeof raw !== "string" || raw.length > 262144) return null
  var displays
  try { displays = JSON.parse(raw) } catch (error) { return null }
  if (!Array.isArray(displays) || displays.length > 64) return null
  var laptops = [], hdmis = [], others = []
  for (var i = 0; i < displays.length; i++) {
    var display = displays[i]
    if (!display || typeof display.name !== "string" || display.name.length > 128) return null
    if (/^(eDP|LVDS|DSI)-[A-Za-z0-9._-]+$/.test(display.name)) laptops.push(display)
    else if (/^HDMI-[A-Za-z0-9._-]+$/.test(display.name)) hdmis.push(display)
    else others.push(display)
  }
  return {
    laptop: laptops.length === 1 ? laptops[0] : null,
    monitor: hdmis.length === 1 ? hdmis[0] : null,
    ambiguous: laptops.length > 1 || hdmis.length > 1,
    others: others
  }
}

function monitorLogicalSize(display) {
  if (!display || display.disabled || typeof display.width !== "number" || typeof display.height !== "number"
      || typeof display.scale !== "number" || !isFinite(display.width) || !isFinite(display.height)
      || !isFinite(display.scale) || display.scale <= 0
      || display.width <= 0 || display.height <= 0
      || display.width > 32768 || display.height > 32768
      || !Number.isInteger(display.transform) || display.transform < 0 || display.transform > 7)
    return null
  var rotated = display.transform % 2 === 1
  return {
    width: Math.round((rotated ? display.height : display.width) / display.scale),
    height: Math.round((rotated ? display.width : display.height) / display.scale)
  }
}

function monitorLayoutCurrent(snapshot) {
  if (!snapshot || snapshot.ambiguous || !snapshot.laptop) return ""
  var laptop = snapshot.laptop, monitor = snapshot.monitor
  if (!laptop.disabled && (!monitor || monitor.disabled)) return "laptop"
  if (laptop.disabled && monitor && !monitor.disabled) return "monitor"
  if (laptop.disabled || !monitor || monitor.disabled
      || (laptop.mirrorOf && laptop.mirrorOf !== "none")
      || (monitor.mirrorOf && monitor.mirrorOf !== "none")) return ""
  var l = monitorLogicalSize(laptop), m = monitorLogicalSize(monitor)
  if (!l || !m || !isFinite(laptop.x) || !isFinite(laptop.y)
      || !isFinite(monitor.x) || !isFinite(monitor.y)) return ""
  function near(a, b) { return Math.abs(a - b) <= 2 }
  if (near(monitor.x, laptop.x + l.width) && near(monitor.y, laptop.y)) return "right"
  if (near(laptop.x, monitor.x + m.width) && near(monitor.y, laptop.y)) return "left"
  if (near(laptop.y, monitor.y + m.height) && near(monitor.x, laptop.x)) return "above"
  return ""
}

function monitorLayoutEnableCommands(snapshot, layout) {
  if (!snapshot || snapshot.ambiguous || !snapshot.laptop
      || (layout !== "laptop" && !snapshot.monitor)
      || ["left", "right", "above", "laptop", "monitor"].indexOf(layout) < 0) return null
  var outputs = layout === "laptop" ? [snapshot.laptop]
    : layout === "monitor" ? [snapshot.monitor] : [snapshot.laptop, snapshot.monitor]
  var disabled = outputs.filter(function(display) { return display.disabled })
  if (disabled.length === 0) return []
  if (disabled.length !== 1 || !/^[A-Za-z0-9._-]+$/.test(disabled[0].name)) return null
  var all = [snapshot.laptop].concat(snapshot.monitor ? [snapshot.monitor] : [], snapshot.others || [])
  var rightEdge = 0, enabled = 0
  for (var i = 0; i < all.length; i++) {
    if (all[i].disabled) continue
    var size = monitorLogicalSize(all[i])
    if (!size || typeof all[i].x !== "number" || !isFinite(all[i].x)) return null
    rightEdge = Math.max(rightEdge, all[i].x + size.width)
    enabled++
  }
  rightEdge = Math.ceil(rightEdge + 32)
  if (enabled === 0 || rightEdge > 100000) return null
  var name = disabled[0].name
  return [
    ["hyprctl", "eval", 'hl.monitor({ output = "' + name + '", position = "' + rightEdge + 'x0" })'],
    ["hyprctl", "eval", 'hl.monitor({ output = "' + name + '", disabled = false })']
  ]
}

function monitorLayoutProfile(snapshot, profile, layout) {
  if (!snapshot || snapshot.ambiguous || !snapshot.laptop || !profile
      || !Array.isArray(profile.outputs)
      || ["left", "right", "above", "laptop", "monitor"].indexOf(layout) < 0
      || (layout !== "laptop" && !snapshot.monitor)) return null
  var laptop = null, monitor = null, others = []
  for (var i = 0; i < profile.outputs.length; i++) {
    var output = profile.outputs[i]
    if (output.name === snapshot.laptop.name) {
      if (laptop) return null
      laptop = output
    } else if (snapshot.monitor && output.name === snapshot.monitor.name) {
      if (monitor) return null
      monitor = output
    } else others.push(output)
  }
  if (!laptop || (snapshot.monitor && !monitor)
      || (snapshot.laptop.mirrorOf && snapshot.laptop.mirrorOf !== "none")
      || (snapshot.monitor && snapshot.monitor.mirrorOf && snapshot.monitor.mirrorOf !== "none"))
    return null
  if (layout === "laptop" || layout === "monitor") {
    laptop.enabled = layout === "laptop"
    if (monitor) monitor.enabled = layout === "monitor"
  } else {
    var l = monitorLogicalSize({ width: laptop.width, height: laptop.height,
      scale: laptop.scale, transform: laptop.transform, disabled: false })
    var m = monitorLogicalSize({ width: monitor.width, height: monitor.height,
      scale: monitor.scale, transform: monitor.transform, disabled: false })
    if (!l || !m) return null
    var baseX = 0
    for (var j = 0; j < others.length; j++) {
      if (!others[j].enabled) continue
      var size = monitorLogicalSize({ width: others[j].width, height: others[j].height,
        scale: others[j].scale, transform: others[j].transform, disabled: false })
      if (!size || typeof others[j].x !== "number" || !isFinite(others[j].x)) return null
      baseX = Math.max(baseX, others[j].x + size.width)
    }
    if (baseX > 100000) return null
    baseX = Math.ceil(baseX)
    laptop.enabled = monitor.enabled = true
    laptop.x = baseX + (layout === "left" ? m.width : 0)
    laptop.y = layout === "above" ? m.height : 0
    monitor.x = baseX + (layout === "right" ? l.width : 0)
    monitor.y = 0
  }
  profile.name = "control-center"
  profile.exec = ""
  return profile
}

function monitorLayoutCommands(snapshot, layout) {
  if (!snapshot || snapshot.ambiguous || !snapshot.laptop
      || ["left", "right", "above", "laptop", "monitor"].indexOf(layout) < 0) return null
  var laptop = snapshot.laptop, monitor = snapshot.monitor
  if (layout !== "laptop" && !monitor) return null
  if ((laptop.mirrorOf && laptop.mirrorOf !== "none")
      || (monitor && monitor.mirrorOf && monitor.mirrorOf !== "none")) return null
  function command(name, value) {
    if (!/^[A-Za-z0-9._-]+$/.test(name)) return null
    return ["hyprctl", "eval", 'hl.monitor({ output = "' + name + '", ' + value + " })"]
  }
  if (layout === "laptop") {
    if (laptop.disabled) return null
    return monitor && !monitor.disabled ? [command(monitor.name, "disabled = true")] : []
  }
  if (layout === "monitor") {
    if (monitor.disabled) return null
    return !laptop.disabled ? [command(laptop.name, "disabled = true")] : []
  }
  var l = monitorLogicalSize(laptop), m = monitorLogicalSize(monitor)
  if (!l || !m) return null
  var others = snapshot.others || [], baseX = 0, rightEdge = 0
  for (var i = 0; i < others.length; i++) {
    if (others[i].disabled) continue
    var size = monitorLogicalSize(others[i])
    if (!size || typeof others[i].x !== "number" || !isFinite(others[i].x)) return null
    baseX = Math.max(baseX, others[i].x + size.width)
  }
  if (typeof laptop.x !== "number" || !isFinite(laptop.x)
      || typeof monitor.x !== "number" || !isFinite(monitor.x)) return null
  rightEdge = Math.ceil(Math.max(baseX + l.width + m.width, laptop.x + l.width, monitor.x + m.width) + 32)
  if (rightEdge > 100000 || baseX > 100000) return null
  baseX = Math.ceil(baseX)
  var laptopPosition = (baseX + (layout === "left" ? m.width : 0)) + "x"
    + (layout === "above" ? m.height : 0)
  var monitorPosition = (baseX + (layout === "right" ? l.width : 0)) + "x0"
  return [
    command(monitor.name, 'position = "' + rightEdge + 'x0"'),
    command(laptop.name, 'position = "' + laptopPosition + '"'),
    command(monitor.name, 'position = "' + monitorPosition + '"')
  ]
}

function tailscaleState(raw, exitCode) {
  if (exitCode === 127) return "Unavailable"
  if (exitCode !== undefined && exitCode !== 0) return null
  var status
  try {
    status = JSON.parse(raw)
  } catch (error) {
    return null
  }
  if (!status || typeof status.BackendState !== "string" || status.BackendState === "")
    return null
  return status.BackendState
}

function tailscaleCommand(state) {
  if (state === "Running") return ["timeout", "15", "tailscale", "down"]
  if (state === "Stopped" || state === "NeedsLogin")
    return ["timeout", "15", "tailscale", "up"]
  return null
}

function audioStreams(raw) {
  var streams
  try {
    streams = JSON.parse(raw)
  } catch (error) {
    return null
  }
  if (!Array.isArray(streams)) return null
  var rows = []
  for (var i = 0; i < streams.length; i++) {
    var stream = streams[i]
    if (!stream || typeof stream.corked !== "boolean" || !stream.properties
        || typeof stream.index !== "number" || !isFinite(stream.index)
        || stream.index < 0 || Math.floor(stream.index) !== stream.index
        || typeof stream.mute !== "boolean") continue
    var title = String(stream.properties["media.name"] || "").trim().slice(0, 512)
    if (!title) continue
    var row = {
      title: title,
      application: String(stream.properties["application.name"] || "").trim().slice(0, 128),
      id: stream.index,
      muted: stream.mute,
      playing: !stream.corked
    }
    var browser = mediaBrowserKey(String(stream.properties["application.process.binary"] || ""))
    if (browser) row.browser = browser
    rows.push(row)
  }
  rows.sort(function(a, b) { return Number(b.playing) - Number(a.playing) })
  return rows
}

function streamMuteCommand(id, muted) {
  if (typeof id !== "number" || !isFinite(id) || id < 0 || Math.floor(id) !== id
      || typeof muted !== "boolean") return null
  return ["timeout", "3", "pactl", "set-sink-input-mute", String(id), muted ? "1" : "0"]
}

function streamForPlayer(player, streams) {
  if (!player) return null
  var title = String(player.trackTitle || "").trim().toLowerCase()
  var identity = String(player.identity || player.desktopEntry || "").trim().toLowerCase()
  if (title.length < 4 || identity === "") return null
  var match = null
  for (var i = 0; streams && i < streams.length; i++) {
    var stream = streams[i]
    var app = String(stream.application || "").trim().toLowerCase()
    var name = String(stream.title || "").trim().toLowerCase()
    if (app === "" || (identity.indexOf(app) < 0 && app.indexOf(identity) < 0)
        || name.indexOf(title) < 0) continue
    if (match) return null
    match = stream
  }
  return match
}

function unmatchedAudioStreams(players, streams) {
  var matched = []
  for (var i = 0; players && i < players.length; i++) {
    var player = players[i]
    if (!player || String(player.dbusName || "").indexOf("playerctld") >= 0) continue
    var stream = streamForPlayer(player, streams)
    if (stream) matched.push(stream.id)
  }
  var result = []
  for (var j = 0; streams && j < streams.length; j++)
    if (matched.indexOf(streams[j].id) < 0) result.push(streams[j])
  return result
}

function mediaBrowserKey(value) {
  var text = String(value || "").toLowerCase()
  var names = ["librewolf", "waterfox", "floorp", "firefox", "chromium", "brave",
    "vivaldi", "opera", "microsoft-edge", "edge", "google-chrome", "chrome", "zen", "thor"]
  for (var i = 0; i < names.length; i++) {
    var name = names[i]
    var pattern = new RegExp("(^|[^a-z0-9])" + name + "([^a-z0-9]|$)")
    if (pattern.test(text)) {
      if (name === "google-chrome") return "chrome"
      if (name === "microsoft-edge") return "edge"
      return name
    }
  }
  return ""
}

function mediaCards(players, streams) {
  var candidates = [], browserIndexes = {}
  for (var i = 0; players && i < players.length; i++) {
    var player = players[i]
    if (!player || String(player.dbusName || "").indexOf("playerctld") >= 0
        || !(player.trackTitle || player.trackArtist || player.trackArtUrl || player.isPlaying)) continue
    candidates.push({
      player: player,
      stream: streamForPlayer(player, streams),
      browser: mediaBrowserKey(player.identity) || mediaBrowserKey(player.desktopEntry)
        || mediaBrowserKey(player.dbusName),
      playing: !!player.isPlaying
    })
  }
  var unmatched = unmatchedAudioStreams(candidates.map(function(card) { return card.player }), streams)
  var claimed = []
  for (var c = 0; c < candidates.length; c++) {
    var candidate = candidates[c]
    if (candidate.stream || candidate.browser) continue
    var identity = String(candidate.player.identity || candidate.player.desktopEntry || "").trim().toLowerCase()
    if (!identity) continue
    var matchingPlayers = candidates.filter(function(other) {
      return String(other.player.identity || other.player.desktopEntry || "").trim().toLowerCase() === identity
    })
    var genericStreams = unmatched.filter(function(item) {
      var app = String(item.application || "").trim().toLowerCase()
      return app === identity && String(item.title || "").trim().toLowerCase() === app
    })
    if (matchingPlayers.length === 1 && genericStreams.length === 1) {
      candidate.stream = genericStreams[0]
      claimed.push(genericStreams[0].id)
    }
  }
  for (var j = 0; j < unmatched.length; j++) {
    var stream = unmatched[j]
    if (!stream || !stream.title || claimed.indexOf(stream.id) >= 0) continue
    candidates.push({
      player: null, stream: stream,
      browser: stream.browser || mediaBrowserKey(stream.application),
      playing: !!stream.playing
    })
  }
  var result = []
  for (var k = 0; k < candidates.length; k++) {
    var card = candidates[k]
    if (!card.browser) {
      result.push(card)
      continue
    }
    var index = browserIndexes[card.browser]
    if (index === undefined) {
      browserIndexes[card.browser] = result.length
      result.push(card)
    } else {
      var current = result[index]
      var score = (card.playing ? 2 : 0) + (card.player ? 1 : 0)
      var currentScore = (current.playing ? 2 : 0) + (current.player ? 1 : 0)
      if (score > currentScore) result[index] = card
    }
  }
  return result
}

function clampPercent(value) {
  if (value === null || value === undefined || String(value).trim() === "") return null
  var number = Number(value)
  if (!isFinite(number)) return null
  return Math.max(0, Math.min(100, Math.round(number)))
}

function volumeFromPercent(value) {
  var percent = clampPercent(value)
  return percent === null ? null : percent / 100
}

function brightnessCommand(monitorName, value) {
  var name = String(monitorName || "").trim()
  var percent = clampPercent(value)
  if (name === "" || percent === null) return null
  return ["omarchy", "brightness", "display", "--no-osd", "--monitor", name, percent + "%"]
}

function wifiAction(network, openSecurity, oweSecurity) {
  if (!network) return "unavailable"
  if (network.connected) return "disconnect"
  if (network.known || network.security === openSecurity || network.security === oweSecurity)
    return "connect"
  return "credentials"
}

function isEnterpriseWifi(network, wpa2EapSecurity, wpaEapSecurity) {
  return !!network && (network.security === wpa2EapSecurity || network.security === wpaEapSecurity)
}

function bluetoothAction(device) {
  if (!device) return "unavailable"
  if (device.connected) return "disconnect"
  if (device.paired || device.bonded || device.trusted) return "connect"
  return "pair"
}

function remainingBatteryTime(seconds) {
  if (seconds === null || seconds === undefined || String(seconds).trim() === "") return null
  var value = Number(seconds)
  if (!isFinite(value) || value <= 0) return null
  var totalMinutes = Math.ceil(value / 60)
  return {
    hours: Math.floor(totalMinutes / 60),
    minutes: totalMinutes % 60
  }
}

function batteryIsHolding(device, onBattery, charging, pendingCharge, fullyCharged) {
  if (!device || !device.isPresent || onBattery) return false
  if (device.state === pendingCharge) return true
  if (device.state === fullyCharged) return device.percentage < 0.99
  if (device.state !== charging || device.percentage >= 0.99) return false
  return (typeof device.changeRate === "number" && isFinite(device.changeRate)
      && device.changeRate >= 0 && device.changeRate <= 0.2)
    || (typeof device.timeToFull === "number" && isFinite(device.timeToFull)
      && device.timeToFull >= 8 * 60 * 60)
}

function powerProfiles(raw) {
  var lines = String(raw || "").trim().split("\n")
  var profiles = []
  var active = ""
  for (var i = 0; i < lines.length; i++) {
    var match = /^(power-saver|balanced|performance)\t([01])$/.exec(lines[i].trim())
    if (!match || profiles.indexOf(match[1]) >= 0 || (match[2] === "1" && active !== ""))
      return null
    profiles.push(match[1])
    if (match[2] === "1") active = match[1]
  }
  return profiles.length > 0 && active !== "" ? { profiles: profiles, active: active } : null
}

function parseKdeConnectDevices(raw) {
  var text = String(raw || "")
  if (text.length > 32768) return null
  var rows = []
  var lines = text.split("\n")
  for (var i = 0; i < lines.length && rows.length < 32; i++) {
    var match = lines[i].trim().match(/^([A-Za-z0-9_-]{1,128})(?::\s+|\s+)(.+)$/)
    if (!match) continue
    var name = match[2].trim()
    if (name === "") continue
    rows.push({ id: match[1], name: name.slice(0, 100) })
  }
  return rows
}

function parseKdeConnectDeviceNames(raw) {
  if (typeof raw !== "string" || raw.length > 32768) return null
  var result
  try { result = JSON.parse(raw) } catch (error) { return null }
  if (!result || result.type !== "a{ss}" || !Array.isArray(result.data)
      || result.data.length !== 1 || !result.data[0] || Array.isArray(result.data[0])
      || typeof result.data[0] !== "object") return null
  var names = result.data[0]
  var ids = Object.keys(names)
  if (ids.length > 32) return null
  var rows = []
  for (var i = 0; i < ids.length; i++) {
    var id = ids[i]
    if (!/^[A-Za-z0-9_-]{1,128}$/.test(id) || typeof names[id] !== "string"
        || names[id].trim() === "") return null
    rows.push({ id: id, name: names[id].trim().slice(0, 100) })
  }
  return rows
}

function phoneAddresses(raw) {
  if (typeof raw !== "string" || raw.length > 16384) return null
  var result
  try { result = JSON.parse(raw) } catch (error) { return null }
  if (!result || result.type !== "as" || !Array.isArray(result.data) || result.data.length > 32)
    return null
  var addresses = []
  for (var i = 0; i < result.data.length; i++) {
    var address = result.data[i]
    if (typeof address !== "string" || address.length > 128
        || !/^[0-9a-fA-F:.]+(?:%[A-Za-z0-9_.-]+)?$/.test(address)
        || !/[.:]/.test(address)) return null
    address = address.replace(/^::ffff:/i, "")
    if (addresses.indexOf(address) < 0) addresses.push(address)
  }
  addresses.sort(function(a, b) { return Number(a.indexOf(":") >= 0) - Number(b.indexOf(":") >= 0) })
  return addresses
}

function mergePhoneDevices(paired, available) {
  var pairedRows = Array.isArray(paired) ? paired : []
  var availableRows = Array.isArray(available) ? available : []
  var rows = []

  for (var i = 0; i < pairedRows.length; i++) {
    var device = pairedRows[i]
    if (!device || !device.id) continue
    var reachable = false
    for (var j = 0; j < availableRows.length; j++) {
      if (availableRows[j] && availableRows[j].id === device.id) {
        reachable = true
        break
      }
    }
    rows.push({ id: device.id, name: device.name, available: reachable, paired: true })
  }

  for (var k = 0; k < availableRows.length; k++) {
    var candidate = availableRows[k]
    if (!candidate || !candidate.id) continue
    var alreadyIncluded = false
    for (var m = 0; m < rows.length; m++) {
      if (rows[m].id === candidate.id) {
        alreadyIncluded = true
        break
      }
    }
    if (!alreadyIncluded)
      rows.push({ id: candidate.id, name: candidate.name, available: true, paired: false })
  }

  return rows
}

function parseAdbDevices(raw) {
  var text = String(raw || "")
  if (text.length > 32768) return null
  var rows = []
  var lines = text.split("\n")
  for (var i = 0; i < lines.length && rows.length < 16; i++) {
    var fields = lines[i].trim().split(/\s+/)
    if (fields.length < 2 || fields[1] !== "device"
        || !/^[A-Za-z0-9._:-]{1,128}$/.test(fields[0])) continue
    var name = fields[0]
    for (var j = 2; j < fields.length; j++) {
      if (fields[j].indexOf("model:") === 0) {
        name = fields[j].slice(6).replace(/_/g, " ")
        break
      }
    }
    rows.push({ serial: fields[0], name: name })
  }
  return rows
}

function adbHasPhoneAddress(raw, addresses) {
  if (typeof raw !== "string" || raw.length > 32768 || !Array.isArray(addresses)) return false
  var matches = raw.match(/\binet\s+(\d{1,3}(?:\.\d{1,3}){3})\/\d{1,2}\b/g) || []
  return matches.some(function(entry) {
    var match = /\binet\s+(\d{1,3}(?:\.\d{1,3}){3})\//.exec(entry)
    return !!match && match[1] !== "127.0.0.1" && addresses.indexOf(match[1]) >= 0
  })
}

function adbKeyguardShowing(raw) {
  if (typeof raw !== "string" || raw.length > 1048576) return false
  var current = /\bisKeyguardShowing=(true|false)\b/.exec(raw)
  if (current) return current[1] === "true"
  return /\bmShowingLockscreen=true\b/.test(raw)
}

// Peers KDE Connect is currently talking to, read from `ss -tnpH` output.
function parseKdeConnectPeers(raw) {
  var text = String(raw || "")
  if (text.length > 65536) return []
  var peers = []
  var lines = text.split("\n")
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].indexOf("kdeconnectd") < 0) continue
    var match = /(\d{1,3}(?:\.\d{1,3}){3})\]?:\d+\s+users:/.exec(lines[i])
    if (!match) continue
    var ip = match[1]
    var octets = ip.split(".")
    var valid = octets.every(function(part) { return Number(part) <= 255 })
    if (!valid || octets[0] === "127" || peers.indexOf(ip) >= 0) continue
    peers.push(ip)
    if (peers.length >= 8) break
  }
  return peers
}

// Endpoints adb advertises over mDNS: Android 11+ wireless debugging
// (_adb-tls-connect) and classic `adb tcpip` (_adb).
function parseAdbMdns(raw) {
  var text = String(raw || "")
  if (text.length > 32768) return []
  var rows = []
  var lines = text.split("\n")
  for (var i = 0; i < lines.length && rows.length < 16; i++) {
    var match = /_adb(-tls-connect)?\._tcp\s+(\d{1,3}(?:\.\d{1,3}){3}):(\d{2,5})\s*$/.exec(lines[i].trim())
    if (match) rows.push({ ip: match[2], port: Number(match[3]), tls: !!match[1] })
  }
  return rows
}

// Addresses to try with `adb connect`. Only phones KDE Connect is talking to
// qualify, so other adb-capable gadgets on the network (TVs, smart displays)
// are never touched; without any KDE Connect peer, only Wireless debugging
// endpoints are tried.
function wirelessAdbTargets(peers, mdnsRows) {
  var targets = []
  function add(target) { if (targets.indexOf(target) < 0) targets.push(target) }
  for (var i = 0; i < mdnsRows.length; i++) {
    var row = mdnsRows[i]
    var known = peers.indexOf(row.ip) >= 0
    if (known || (peers.length === 0 && row.tls)) add(row.ip + ":" + row.port)
  }
  for (var j = 0; j < peers.length; j++) add(peers[j] + ":5555")
  return targets
}

// State column ("device", "unauthorized", ...) of one serial in `adb devices`.
function adbDeviceState(raw, serial) {
  var lines = String(raw || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var fields = lines[i].trim().split(/\s+/)
    if (fields.length >= 2 && fields[0] === serial) return fields[1]
  }
  return ""
}

function adbConnectSucceeded(raw) {
  return /^(already )?connected to /m.test(String(raw || ""))
}

function adbNeedsApproval(raw) {
  return /failed to authenticate|unauthorized/i.test(String(raw || ""))
}

// The pairing endpoint the phone advertises while "Pair device with pairing code" is open.
function parseAdbPairing(raw) {
  var text = String(raw || "")
  if (text.length > 32768) return null
  var match = /_adb-tls-pairing\._tcp\s+(\d{1,3}(?:\.\d{1,3}){3}:\d{2,5})\s*$/m.exec(text)
  return match ? match[1] : null
}

function adbPairSucceeded(raw) {
  return /Successfully paired/i.test(String(raw || ""))
}

function isAdbEndpoint(value) {
  return /^\d{1,3}(\.\d{1,3}){3}:\d{2,5}$/.test(String(value || ""))
}
