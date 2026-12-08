
import os, strutils, json, algorithm

const PciPath = "/sys/bus/pci/devices"

proc readFileSafe(path: string): string =
  try:
    if fileExists(path):
      return readFile(path).strip()
  except IOError:
    discard

  return "Unknown"

proc detectPciDevices(): JsonNode =
  result = newJArray()

  if not dirExists(PciPath):
    return

  var addresses: seq[string] = @[]

  for kind, path in walkDir(PciPath):
    if kind == pcDir:
      addresses.add(lastPathPart(path))

  addresses.sort()

  for address in addresses:
    let path = PciPath / address

    result.add(%*{
      "address": address,
      "vendor_id": readFileSafe(path / "vendor"),
      "device_id": readFileSafe(path / "device"),
      "class": readFileSafe(path / "class"),

      "current_link_speed":
        readFileSafe(path / "current_link_speed"),

      "current_link_width":
        readFileSafe(path / "current_link_width"),

      "maximum_link_speed":
        readFileSafe(path / "max_link_speed"),

      "maximum_link_width":
        readFileSafe(path / "max_link_width")
    })

proc main() =
  let devices = detectPciDevices()

  let output = %*{
    "benchmark": "motherboard_pcie_inventory",
    "language": "Nim",
    "platform": "Linux",
    "device_count": devices.len,
    "sysfs_available": dirExists(PciPath),
    "devices": devices
  }

  echo output.pretty()

main()
