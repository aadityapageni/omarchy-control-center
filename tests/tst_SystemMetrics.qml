import QtQuick
import QtTest
import "../SystemMetricsModel.js" as Metrics

TestCase {
  name: "SystemMetrics"

  function test_cpu_delta_and_memory() {
    var before = Metrics.parseCpuAndMemory(
      "cpu 100 0 50 850 20 0 0 0 1000 2000\nMemTotal: 1000 kB\nMemAvailable: 600 kB\n")
    var after = Metrics.parseCpuAndMemory(
      "cpu 110 0 60 920 30 0 0 0 2000 4000\nMemTotal: 1000 kB\nMemAvailable: 500 kB\n")
    compare(before.memory, 40)
    compare(after.memory, 50)
    compare(Metrics.cpuPercent(before.cpu, after.cpu), 20)
    compare(Metrics.cpuPercent(null, after.cpu), null)
    compare(Metrics.cpuPercent(after.cpu, before.cpu), null)
    compare(Metrics.parseCpuAndMemory("MemTotal: 0 kB").memory, null)
  }

  function test_disk_availability() {
    compare(Metrics.parseFreeSpace("1K-blocks Avail\n 1000 580\n 2000 1500\n"),
            { root: 58, home: 75 })
    compare(Metrics.parseFreeSpace("1K-blocks Avail\n 100 0\n 0 0\n"),
            { root: 0, home: null })
    compare(Metrics.parseFreeSpace("1K-blocks Avail\n 100 -5\n 100 150\n"),
            { root: 0, home: 100 })
    compare(Metrics.parseFreeSpace("header\n100 20\n"), null)
    compare(Metrics.parseFreeSpace("header\nunavailable\n100 23\n"),
            { root: null, home: 23 })
  }

  function test_package_temperature_ignores_other_sensors() {
    compare(Metrics.packageTemperature(JSON.stringify({
      "amdgpu-pci-0500": { "edge": { "temp1_input": 52 } },
      "k10temp-pci-00c3": { "Tctl": { "temp1_input": 74.4 } }
    })), 74)
    compare(Metrics.packageTemperature(JSON.stringify({
      "coretemp-isa-0000": { "Package id 0": { "temp1_input": 61.6 } }
    })), 62)
    compare(Metrics.packageTemperature('{"nvme-pci-1":{"Composite":{"temp1_input":42}}}'), null)
    compare(Metrics.packageTemperature("invalid"), null)
  }
}
