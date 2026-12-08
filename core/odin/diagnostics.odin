package main

import "core:fmt"
import "core:os"

// ==========================================
// PCBENCH CORE — DIAGNOSTICS
// ==========================================

Diagnostic_Severity :: enum {
    INFO,
    WARNING,
    ERROR,
    CRITICAL,
}

Diagnostic_Result :: struct {
    severity: Diagnostic_Severity,
    category: string,
    message: string,
    successful: bool,
}

Diagnostic_Report :: struct {
    checks: [dynamic]Diagnostic_Result,

    total_checks: u32,
    passed_checks: u32,
    failed_checks: u32,
}

// ==========================================
// INITIALIZATION
// ==========================================

diagnostics_init :: proc(report: ^Diagnostic_Report) {
    report.checks = make([dynamic]Diagnostic_Result)
    report.total_checks = 0
    report.passed_checks = 0
    report.failed_checks = 0
}

diagnostics_destroy :: proc(report: ^Diagnostic_Report) {
    delete(report.checks)

    report.total_checks = 0
    report.passed_checks = 0
    report.failed_checks = 0
}

// ==========================================
// ADD DIAGNOSTIC
// ==========================================

diagnostics_add :: proc(
    report: ^Diagnostic_Report,
    result: Diagnostic_Result,
) {
    append(&report.checks, result)

    report.total_checks += 1

    if result.successful {
        report.passed_checks += 1
    } else {
        report.failed_checks += 1
    }
}

// ==========================================
// SEVERITY LABELS
// ==========================================

diagnostics_severity_string :: proc(
    severity: Diagnostic_Severity,
) -> string {
    switch severity {
    case .INFO:     return "INFO"
    case .WARNING:  return "WARNING"
    case .ERROR:    return "ERROR"
    case .CRITICAL: return "CRITICAL"
    }

    return "UNKNOWN"
}

// ==========================================
// DIRECTORY CHECK
// ==========================================

diagnostics_check_directory :: proc(
    report: ^Diagnostic_Report,
    path: string,
) {
    info, err := os.stat(path)

    if err == nil && info.is_dir {
        diagnostics_add(report, Diagnostic_Result {
            severity = .INFO,
            category = "FILESYSTEM",
            message = "Directory is accessible",
            successful = true,
        })
    } else {
        diagnostics_add(report, Diagnostic_Result {
            severity = .ERROR,
            category = "FILESYSTEM",
            message = "Directory is missing or inaccessible",
            successful = false,
        })
    }
}

// ==========================================
// EXECUTABLE CHECK
// ==========================================

diagnostics_check_executable :: proc(
    report: ^Diagnostic_Report,
    executable: string,
) {
    if len(executable) == 0 {
        diagnostics_add(report, Diagnostic_Result {
            severity = .ERROR,
            category = "DEPENDENCY",
            message = "Executable path is empty",
            successful = false,
        })

        return
    }

    info, err := os.stat(executable)

    if err == nil && !info.is_dir {
        diagnostics_add(report, Diagnostic_Result {
            severity = .INFO,
            category = "DEPENDENCY",
            message = "Executable file exists",
            successful = true,
        })
    } else {
        diagnostics_add(report, Diagnostic_Result {
            severity = .WARNING,
            category = "DEPENDENCY",
            message = "Executable file was not found",
            successful = false,
        })
    }
}

// ==========================================
// PLATFORM CHECK
// ==========================================

diagnostics_check_platform :: proc(
    report: ^Diagnostic_Report,
) {
    platform := platform_get_info()

    supported := platform.operating_system != .UNKNOWN &&
                 platform.operating_system != .WASM

    diagnostics_add(report, Diagnostic_Result {
        severity = .INFO,
        category = "PLATFORM",
        message = platform.operating_system_name +
                  " / " + platform.architecture_name,
        successful = supported,
    })
}

// ==========================================
// SUMMARY
// ==========================================

diagnostics_print :: proc(report: ^Diagnostic_Report) {
    fmt.println("PCBench Diagnostics")
    fmt.println("====================")

    for result in report.checks {
        fmt.printf(
            "[%s] %s: %s\n",
            diagnostics_severity_string(result.severity),
            result.category,
            result.message,
        )
    }

    fmt.println("\nDiagnostic Summary")
    fmt.println("------------------")

    fmt.printf("Total checks: %d\n", report.total_checks)
    fmt.printf("Passed: %d\n", report.passed_checks)
    fmt.printf("Failed: %d\n", report.failed_checks)
}
