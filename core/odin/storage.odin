package main

import "core:fmt"

// ==========================================
// PCBENCH CORE — STORAGE
// ==========================================

Storage_Interface :: enum {
    UNKNOWN,
    SATA,
    NVME,
    USB,
    SAS,
    OTHER,
}

Storage_Device :: struct {
    name: string,
    model: string,
    serial: string,

    interface: Storage_Interface,

    capacity_bytes: u64,
    available: bool,
    removable: bool,
}

// ==========================================
// STORAGE INVENTORY
// ==========================================

Storage_Inventory :: struct {
    devices: [dynamic]Storage_Device,
}

storage_inventory_init :: proc(inventory: ^Storage_Inventory) {
    inventory.devices = make([dynamic]Storage_Device)
}

storage_inventory_destroy :: proc(inventory: ^Storage_Inventory) {
    delete(inventory.devices)
}

// ==========================================
// STORAGE REGISTRATION
// ==========================================

storage_register :: proc(
    inventory: ^Storage_Inventory,
    device: Storage_Device,
) -> bool {
    if len(device.name) == 0 {
        log_error("STORAGE", "Storage device name cannot be empty")
        return false
    }

    for existing in inventory.devices {
        if existing.name == device.name {
            log_warning("STORAGE", "Duplicate storage device")
            return false
        }
    }

    append(&inventory.devices, device)

    log_info("STORAGE", "Storage device registered")
    return true
}

// ==========================================
// STORAGE INTERFACE LABELS
// ==========================================

storage_interface_string :: proc(
    interface: Storage_Interface,
) -> string {
    switch interface {
    case .UNKNOWN: return "Unknown"
    case .SATA:    return "SATA"
    case .NVME:    return "NVMe"
    case .USB:     return "USB"
    case .SAS:     return "SAS"
    case .OTHER:   return "Other"
    }

    return "Unknown"
}

// ==========================================
// STORAGE COUNTING
// ==========================================

storage_count :: proc(inventory: ^Storage_Inventory) -> int {
    return len(inventory.devices)
}

storage_count_interface :: proc(
    inventory: ^Storage_Inventory,
    interface: Storage_Interface,
) -> int {
    count := 0

    for device in inventory.devices {
        if device.interface == interface {
            count += 1
        }
    }

    return count
}

storage_count_nvme :: proc(
    inventory: ^Storage_Inventory,
) -> int {
    return storage_count_interface(inventory, .NVME)
}

storage_count_sata :: proc(
    inventory: ^Storage_Inventory,
) -> int {
    return storage_count_interface(inventory, .SATA)
}

// ==========================================
// STORAGE DISPLAY
// ==========================================

storage_inventory_print :: proc(inventory: ^Storage_Inventory) {
    fmt.println("PCBench Storage Inventory")
    fmt.println("==========================")

    for device in inventory.devices {
        fmt.printf(
            "%s | %s | %s | %d bytes\n",
            device.name,
            device.model,
            storage_interface_string(device.interface),
            device.capacity_bytes,
        )
    }

    fmt.printf("\nTotal drives: %d\n", storage_count(inventory))
    fmt.printf("NVMe drives: %d\n", storage_count_nvme(inventory))
    fmt.printf("SATA drives: %d\n", storage_count_sata(inventory))
}
