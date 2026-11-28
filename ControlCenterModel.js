.pragma library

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
