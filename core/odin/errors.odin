package main

import "core:fmt"

// ==========================================
// PCBENCH CORE — ERROR HANDLING
// ==========================================

// Error severity levels.
Error_Severity :: enum {
    INFO,
    WARNING,
    ERROR,
    CRITICAL,
}

// Standard PCBench error codes.
Error_Code :: enum u32 {
    NONE = 0,

    INVALID_ARGUMENT,
    NOT_INITIALIZED,
    OUT_OF_MEMORY,
    IO_ERROR,
    UNSUPPORTED,
    NOT_FOUND,
    PERMISSION_DENIED,
    TIMEOUT,
    PROCESS_FAILED,
    HARDWARE_UNAVAILABLE,
    DEPENDENCY_MISSING,
    JSON_ERROR,
    ADAPTER_ERROR,
    INTERNAL_ERROR,
}

// Describes a PCBench error.
PCBench_Error :: struct {
    code:     Error_Code,
    severity: Error_Severity,
    source:   string,
    message:  string,
}

// ==========================================
// ERROR MESSAGE LOOKUP
// ==========================================

error_code_string :: proc(code: Error_Code) -> string {
    switch code {
    case .NONE:
        return "No error"
    case .INVALID_ARGUMENT:
        return "Invalid argument"
    case .NOT_INITIALIZED:
        return "PCBench is not initialized"
    case .OUT_OF_MEMORY:
        return "Out of memory"
    case .IO_ERROR:
        return "Input/output error"
    case .UNSUPPORTED:
        return "Operation not supported"
    case .NOT_FOUND:
        return "Requested resource not found"
    case .PERMISSION_DENIED:
        return "Permission denied"
    case .TIMEOUT:
        return "Operation timed out"
    case .PROCESS_FAILED:
        return "External process failed"
    case .HARDWARE_UNAVAILABLE:
        return "Hardware unavailable"
    case .DEPENDENCY_MISSING:
        return "Required dependency missing"
    case .JSON_ERROR:
        return "JSON processing error"
    case .ADAPTER_ERROR:
        return "Benchmark adapter error"
    case .INTERNAL_ERROR:
        return "Internal PCBench error"
    }

    return "Unknown error"
}

// ==========================================
// ERROR CONSTRUCTION
// ==========================================

make_error :: proc(
    code: Error_Code,
    severity: Error_Severity,
    source: string,
    message: string,
) -> PCBench_Error {
    return PCBench_Error{
        code = code,
        severity = severity,
        source = source,
        message = message,
    }
}

// ==========================================
// ERROR REPORTING
// ==========================================

report_error :: proc(err: PCBench_Error) {
    severity_name := "UNKNOWN"

    switch err.severity {
    case .INFO:
        severity_name = "INFO"
    case .WARNING:
        severity_name = "WARNING"
    case .ERROR:
        severity_name = "ERROR"
    case .CRITICAL:
        severity_name = "CRITICAL"
    }

    fmt.printf(
        "[%s] [%s] %s: %s\n",
        severity_name,
        error_code_string(err.code),
        err.source,
        err.message,
    )
}

// ==========================================
// ERROR CHECKING
// ==========================================

has_error :: proc(err: PCBench_Error) -> bool {
    return err.code != .NONE
}

is_critical :: proc(err: PCBench_Error) -> bool {
    return err.severity == .CRITICAL
}

is_warning :: proc(err: PCBench_Error) -> bool {
    return err.severity == .WARNING
}
