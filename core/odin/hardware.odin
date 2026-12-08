package main

// ==========================================
// PCBENCH CORE — HARDWARE IDENTIFICATION
// ==========================================

Hardware_Category :: enum {
    UNKNOWN,
    CPU,
    GPU,
    MEMORY,
    MOTHERBOARD,
    STORAGE,
    NETWORK,
    AUDIO,
    USB,
    DISPLAY,
}

// ==========================================
// HARDWARE DEVICE INFORMATION
// ==========================================

Hardware_Device :: struct {
    category: Hardware_Category,

    name:     string,
    vendor:   string,
    model:    string,

    identifier: string,
    driver:     string,

    available: bool,
}

// ==========================================
// HARDWARE INVENTORY
// ==========================================

Hardware_Inventory :: struct {
    devices: [dynamic]Hardware_Device,
}

// ==========================================
// INVENTORY MANAGEMENT
// ==========================================

hardware_inventory_init :: proc(
    inventory: ^Hardware_Inventory,
) {
    inventory.devices = make([dynamic]Hardware_Device)
}

hardware_inventory_destroy :: proc(
    inventory: ^Hardware_Inventory,
) {
    delete(inventory.devices)
}

// ==========================================
// DEVICE REGISTRATION
// ==========================================

hardware_register :: proc(
    inventory: ^Hardware_Inventory,
    device: Hardware_Device,
) -> bool {
    if len(device.name) == 0 {
        log_error("HARDWARE", "Cannot register unnamed hardware")
        return false
    }

    append(&inventory.devices, device)
    return true
}

// ==========================================
// INVENTORY QUERIES
// ==========================================

hardware_count :: proc(
    inventory: ^Hardware_Inventory,
) -> int {
    return len(inventory.devices)
}

hardware_count_category :: proc(
    inventory: ^Hardware_Inventory,
    category: Hardware_Category,
) -> int {
    count := 0

    for device in inventory.devices {
        if device.category == category {
            count += 1
        }
    }

    return count
}

// ==========================================
// CATEGORY NAMES
// ==========================================

hardware_category_string :: proc(
    category: Hardware_Category,
) -> string {
    switch category {
    case .UNKNOWN:     return "Unknown"
    case .CPU:         return "CPU"
    case .GPU:         return "GPU"
    case .MEMORY:      return "Memory"
    case .MOTHERBOARD: return "Motherboard"
    case .STORAGE:     return "Storage"
    case .NETWORK:     return "Network"
    case .AUDIO:       return "Audio"
    case .USB:         return "USB"
    case .DISPLAY:     return "Display"
    }

    return "Unknown"
}
