
import os
import json

struct SATADevice {
	name          string
	model         string
	serial        string
	state         string
	device_path   string
	capacity_bytes u64
	transport     string
}

fn read_safe(path string) string {
	if !os.exists(path) {
		return 'Unknown'
	}

	return os.read_file(path) or { 'Unknown' }.trim_space()
}

fn detect_sata_devices() []SATADevice {
	mut devices := []SATADevice{}

	entries := os.ls('/sys/block') or {
		return devices
	}

	for entry in entries {
		if !entry.starts_with('sd') {
			continue
		}

		base := '/sys/block/${entry}'
		device_base := '${base}/device'

		// Resolve the device's sysfs path to identify its transport.
		resolved := os.real_path(device_base) or {
			continue
		}

		// SATA devices normally expose an ATA transport in sysfs.
		if !resolved.contains('/ata') {
			continue
		}

		sectors := read_safe('${base}/size')
		capacity := if sectors != 'Unknown' {
			sectors.u64() * 512
		} else {
			u64(0)
		}

		devices << SATADevice{
			name: entry
			model: read_safe('${device_base}/model')
			serial: read_safe('${device_base}/serial')
			state: read_safe('${device_base}/state')
			device_path: '/dev/${entry}'
			capacity_bytes: capacity
			transport: 'ATA'
		}
	}

	return devices
}

fn main() {
	devices := detect_sata_devices()

	output := {
		'benchmark': 'motherboard_sata_inventory'
		'language': 'V'
		'platform': 'Linux'
		'device_count': devices.len
		'devices': devices
	}

	println(json.encode(output))
}
