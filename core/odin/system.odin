package main

// ==========================================
// PCBENCH CORE — SYSTEM INFORMATION
// ==========================================

System_Info :: struct {
    operating_system: string,
    architecture:     string,
    endianness:       string,
    pointer_bits:     int,
    is_64_bit:        bool,
    is_little_endian: bool,
}

// ==========================================
// SYSTEM IDENTIFICATION
// ==========================================

get_system_info :: proc() -> System_Info {
    pointer_bits := size_of(rawptr) * 8

    return System_Info{
        operating_system = ODIN_OS_STRING,
        architecture     = ODIN_ARCH_STRING,
        endianness       = ODIN_ENDIAN_STRING,
        pointer_bits     = pointer_bits,
        is_64_bit        = pointer_bits == 64,
        is_little_endian = ODIN_ENDIAN_STRING == "little",
    }
}

// ==========================================
// SYSTEM INFORMATION DISPLAY
// ==========================================

print_system_info :: proc() {
    info := get_system_info()

    import "core:fmt"

    fmt.println("PCBench System Information")
    fmt.println("--------------------------")
    fmt.printf("Operating System: %s\n", info.operating_system)
    fmt.printf("Architecture:     %s\n", info.architecture)
    fmt.printf("Endianness:       %s\n", info.endianness)
    fmt.printf("Pointer Width:    %d-bit\n", info.pointer_bits)
}
