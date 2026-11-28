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
    compare(Metrics.parseFreeSpace("    Avail\n 1048576\n 2097152\n"),
            { root: 1048576, home: 2097152 })
    compare(Metrics.parseFreeSpace("Avail\n12\n"), null)
    compare(Metrics.parseFreeSpace("Avail\nunavailable\n23\n"), null)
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
