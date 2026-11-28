.pragma library

function parseCpuAndMemory(raw) {
  var text = String(raw || "")
  var cpu = /^cpu\s+([^\n]+)/m.exec(text)
  var total = /^MemTotal:\s+(\d+)/m.exec(text)
  var available = /^MemAvailable:\s+(\d+)/m.exec(text)
  var result = { cpu: null, memory: null }
  if (cpu) {
    var values = cpu[1].trim().split(/\s+/).slice(0, 8).map(Number)
    if (values.length >= 4 && values.every(function(value) { return isFinite(value) && value >= 0 })) {
      result.cpu = {
        total: values.reduce(function(sum, value) { return sum + value }, 0),
        idle: values[3] + (values.length > 4 ? values[4] : 0)
      }
    }
  }
  if (total && available && Number(total[1]) > 0) {
    result.memory = Math.round(Math.max(0, Math.min(1,
      1 - Number(available[1]) / Number(total[1]))) * 100)
  }
  return result
}

function cpuPercent(previous, current) {
  if (!previous || !current) return null
  var total = current.total - previous.total
  var idle = current.idle - previous.idle
  if (total <= 0 || idle < 0 || idle > total) return null
  return Math.round((total - idle) * 100 / total)
}

function parseFreeSpace(raw) {
  var lines = String(raw || "").trim().split(/\n/)
  if (lines.length !== 3) return null
  function percent(line) {
    var match = /^\s*(\d+)\s+(-?\d+)\s*$/.exec(line)
    if (!match || Number(match[1]) <= 0) return null
    return Math.round(Math.max(0, Math.min(1, Number(match[2]) / Number(match[1]))) * 100)
  }
  return { root: percent(lines[1]), home: percent(lines[2]) }
}

function packageTemperature(raw) {
  var chips
  try {
    chips = JSON.parse(String(raw || ""))
  } catch (error) {
    return null
  }
  if (!chips || typeof chips !== "object") return null
  var names = Object.keys(chips)
  var labels = ["Package id 0", "Tdie", "Tctl", "CPU"]
  for (var i = 0; i < labels.length; i++) {
    for (var j = 0; j < names.length; j++) {
      if (!/^(coretemp|k10temp|zenpower|thinkpad)-/i.test(names[j])) continue
      var chip = chips[names[j]]
      var entry = chip && chip[labels[i]]
      if (!entry || typeof entry !== "object") continue
      var keys = Object.keys(entry)
      for (var k = 0; k < keys.length; k++) {
        var value = entry[keys[k]]
        if (/^temp\d+_input$/.test(keys[k]) && typeof value === "number"
            && isFinite(value) && value > -50 && value < 200) return Math.round(value)
      }
    }
  }
  return null
}
