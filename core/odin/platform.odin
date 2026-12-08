package main

import "core:fmt"

// ==========================================
// PCBENCH CORE — PLATFORM DETECTION
// ==========================================

Platform_OS :: enum {
    UNKNOWN,
    WINDOWS,
    LINUX,
    MACOS,
    FREEBSD,
    ANDROID,
    IOS,
    WASM,
}

Platform_Architecture :: enum {
    ARCH_UNKNOWN,
    X86,
    X86_64,
    ARM32,
    ARM64,
    WASM32,
    WASM64,
}

// ==========================================
// PLATFORM INFORMATION
// ==========================================

Platform_Info :: struct {
    operating_system: Platform_OS,
    architecture: Platform_Architecture,

    operating_system_name: string,
    architecture_name: string,

    is_64_bit: bool,
    supports_native_execution: bool,
}

// ==========================================
// OPERATING SYSTEM DETECTION
// ==========================================

platform_detect_os :: proc() -> Platform_OS {
    switch ODIN_OS {
    case .Windows:
        return .WINDOWS
    case .Linux:
        return .LINUX
    case .Darwin:
        return .MACOS
    case .FreeBSD:
        return .FREEBSD
    case .Android:
        return .ANDROID
    case .iOS:
        return .IOS
    case .Wasm:
        return .WASM
    }

    return .UNKNOWN
}

// ==========================================
// ARCHITECTURE DETECTION
// ==========================================

platform_detect_architecture :: proc() -> Platform_Architecture {
    switch ODIN_ARCH {
    case .i386:
        return .X86
    case .amd64:
        return .X86_64
    case .arm32:
        return .ARM32
    case .arm64:
        return .ARM64
    case .wasm32:
        return .WASM32
    case .wasm64:
        return .WASM64
    }

    return .ARCH_UNKNOWN
}

// ==========================================
// PLATFORM INFORMATION
// ==========================================

platform_get_info :: proc() -> Platform_Info {
    os := platform_detect_os()
    arch := platform_detect_architecture()

    os_name := platform_os_string(os)
    arch_name := platform_arch_string(arch)

    return Platform_Info {
        operating_system = os,
        architecture = arch,

        operating_system_name = os_name,
        architecture_name = arch_name,

        is_64_bit = arch == .X86_64 ||
                    arch == .ARM64 ||
                    arch == .WASM64,

        supports_native_execution = os != .WASM &&
                                   os != .UNKNOWN,
    }
}

// ==========================================
// OPERATING SYSTEM LABELS
// ==========================================

platform_os_string :: proc(os: Platform_OS) -> string {
    switch os {
    case .WINDOWS: return "Windows"
    case .LINUX:   return "Linux"
    case .MACOS:   return "macOS"
    case .FREEBSD: return "FreeBSD"
    case .ANDROID: return "Android"
    case .IOS:     return "iOS"
    case .WASM:    return "WebAssembly"
    case .UNKNOWN: return "Unknown"
    }

    return "Unknown"
}

// ==========================================
// ARCHITECTURE LABELS
// ==========================================

platform_arch_string :: proc(
    arch: Platform_Architecture,
) -> string {
    switch arch {
    case .X86:       return "x86"
    case .X86_64:    return "x86-64"
    case .ARM32:     return "ARM32"
    case .ARM64:     return "ARM64"
    case .WASM32:    return "WebAssembly 32-bit"
    case .WASM64:    return "WebAssembly 64-bit"
    case .ARCH_UNKNOWN: return "Unknown"
    }

    return "Unknown"
}

// ==========================================
// PLATFORM DISPLAY
// ==========================================

platform_print :: proc(info: Platform_Info) {
    fmt.println("PCBench Platform Information")
    fmt.println("=============================")

    fmt.printf(
        "Operating System: %s\n",
        info.operating_system_name,
    )

    fmt.printf(
        "Architecture: %s\n",
        info.architecture_name,
    )

    fmt.printf(
        "64-bit: %v\n",
        info.is_64_bit,
    )

    fmt.printf(
        "Native Execution: %v\n",
        info.supports_native_execution,
    )
}
