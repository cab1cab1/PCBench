
import std/[os, strutils, json, tables]

const PciDevices = "/sys/bus/pci/devices"

proc readSysfs(path: string): string =
  try:
    if fileExists(path):
      return readFile(path).strip()
  except IOError:
    discard

  return "Unknown"

proc generation(speed: string): string =
  case speed
  of "2.5 GT/s": "PCIe 1.0"
  of "5.0 GT/s": "PCIe 2.0"
  of "8.0 GT/s": "PCIe 3.0"
  of "16.0 GT/s": "PCIe 4.0"
  of "32.0 GT/s": "PCIe 5.0"
  of "64.0 GT/s": "PCIe 6.0"
  else: "Unknown"

proc main() =
  var devices = newJArray()

  if not dirExists(PciDevices):
    echo "ERROR: PCI device information unavailable."
    quit(1)

  for kind, path in walkDir(PciDevices):
    if kind != pcDir:
      continue

    let classCode = readSysfs(path / "class")

    # NVMe controllers generally use PCI class 0x010802.
    if classCode != "0x010802":
      continue

    let speed = readSysfs(path / "current_link_speed")
    let width = readSysfs(path / "current_link_width")

    var device = newJObject()
    device["pci_address"] = %lastPathPart(path)
    device["vendor_id"] = %readSysfs(path / "vendor")
    device["device_id"] = %readSysfs(path / "device")
    device["class"] = %classCode
    device["current_link_speed"] = %speed
    device["current_link_width"] = %width
    device["pcie_generation"] = %generation(speed)

    device["maximum_link_speed"] =
      %readSysfs(path / "max_link_speed")

    device["maximum_link_width"] =
      %readSysfs(path / "max_link_width")

    devices.add(device)

  var output = newJObject()
  output["benchmark"] = %"nvme_pcie_identification"
  output["controller_count"] = %devices.len
  output["controllers"] = devices

  echo output.pretty()

when isMainModule:
  main()
