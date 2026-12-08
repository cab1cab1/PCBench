package main

import "core:fmt"

// ==========================================
// PCBENCH CORE — VERSION MANAGEMENT
// ==========================================

Version_Info :: struct {
    major: u32,
    minor: u32,
    patch: u32,

    build: string,
    channel: string,
}

// ==========================================
// CURRENT BUILD INFORMATION
// ==========================================

PCBENCH_BUILD :: Version_Info {
    major = VERSION_MAJOR,
    minor = VERSION_MINOR,
    patch = VERSION_PATCH,

    build = "development",
    channel = "stable",
}

// ==========================================
// VERSION COMPARISON
// ==========================================

version_compare :: proc(
    a: Version_Info,
    b: Version_Info,
) -> i32 {
    if a.major != b.major {
        return i32(a.major) - i32(b.major)
    }

    if a.minor != b.minor {
        return i32(a.minor) - i32(b.minor)
    }

    if a.patch != b.patch {
        return i32(a.patch) - i32(b.patch)
    }

    return 0
}

// ==========================================
// COMPATIBILITY CHECK
// ==========================================

version_is_compatible :: proc(
    required: Version_Info,
    current: Version_Info,
) -> bool {
    // Different major versions are incompatible.
    if required.major != current.major {
        return false
    }

    // The current engine must meet the required version.
    return version_compare(current, required) >= 0
}

// ==========================================
// VERSION FORMATTING
// ==========================================

version_string :: proc(version: Version_Info) -> string {
    return fmt.aprintf(
        "%d.%d.%d",
        version.major,
        version.minor,
        version.patch,
    )
}

version_full_string :: proc(version: Version_Info) -> string {
    return fmt.aprintf(
        "%d.%d.%d-%s+%s",
        version.major,
        version.minor,
        version.patch,
        version.channel,
        version.build,
    )
}

// ==========================================
// VERSION DISPLAY
// ==========================================

version_print :: proc(version: Version_Info) {
    fmt.println("PCBench Version Information")
    fmt.println("============================")

    fmt.printf("Version: %s\n", version_string(version))
    fmt.printf("Build: %s\n", version.build)
    fmt.printf("Channel: %s\n", version.channel)

    fmt.printf(
        "Full identification: %s\n",
        version_full_string(version),
    )
}
