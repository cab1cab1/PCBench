package main

import "core:fmt"

// ==========================================
// PCBENCH CORE — VERSION
// ==========================================

VERSION_MAJOR :: 1
VERSION_MINOR :: 0
VERSION_PATCH :: 0

// ==========================================
// PCBENCH CORE — STATUS CODES
// ==========================================

Status :: enum u32 {
    OK = 0,

    INVALID_ARGUMENT,
    NOT_INITIALIZED,
    OUT_OF_MEMORY,
    IO_ERROR,
    UNSUPPORTED,
    NOT_FOUND,
    PERMISSION_DENIED,
    INTERNAL_ERROR,
}

// ==========================================
// PCBENCH CORE — VERSION INFORMATION
// ==========================================

Version :: struct {
    major: u32,
    minor: u32,
    patch: u32,
}

PCBENCH_VERSION :: Version{
    VERSION_MAJOR,
    VERSION_MINOR,
    VERSION_PATCH,
}

// ==========================================
// PCBENCH CORE — STATUS INFORMATION
// ==========================================

status_string :: proc(status: Status) -> string {
    switch status {
    case .OK:
        return "OK"
    case .INVALID_ARGUMENT:
        return "Invalid argument"
    case .NOT_INITIALIZED:
        return "Not initialized"
    case .OUT_OF_MEMORY:
        return "Out of memory"
    case .IO_ERROR:
        return "Input/output error"
    case .UNSUPPORTED:
        return "Unsupported operation"
    case .NOT_FOUND:
        return "Not found"
    case .PERMISSION_DENIED:
        return "Permission denied"
    case .INTERNAL_ERROR:
        return "Internal error"
    }

    return "Unknown status"
}

// ==========================================
// PCBENCH CORE — ENTRY POINT
// ==========================================

main :: proc() {
    fmt.println("PCBench Core")
    fmt.printf(
        "Version: %d.%d.%d\n",
        PCBENCH_VERSION.major,
        PCBENCH_VERSION.minor,
        PCBENCH_VERSION.patch,
    )

    fmt.printf("Core status: %s\n", status_string(.OK))
}
