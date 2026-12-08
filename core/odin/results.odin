package main

import "core:fmt"
import "core:time"

// ==========================================
// PCBENCH CORE — RESULTS
// ==========================================

Benchmark_Status :: enum {
    PENDING,
    RUNNING,
    COMPLETED,
    FAILED,
    SKIPPED,
}

// ==========================================
// INDIVIDUAL BENCHMARK RESULT
// ==========================================

Benchmark_Result :: struct {
    benchmark_id: string,
    benchmark_name: string,
    component: string,
    language: string,

    status: Benchmark_Status,

    score: f64,
    duration_ms: f64,

    successful: bool,
    error_message: string,
}

// ==========================================
// COMPLETE BENCHMARK REPORT
// ==========================================

Benchmark_Report :: struct {
    application: string,
    version: string,

    run_id: string,
    timestamp: string,

    system_name: string,

    results: [dynamic]Benchmark_Result,
}

// ==========================================
// RESULT MANAGEMENT
// ==========================================

results_init :: proc(report: ^Benchmark_Report) {
    report.application = "PCBench"
    report.version = "1.0.0"

    report.results = make([dynamic]Benchmark_Result)
}

results_destroy :: proc(report: ^Benchmark_Report) {
    delete(report.results)
}

// ==========================================
// RESULT REGISTRATION
// ==========================================

results_add :: proc(
    report: ^Benchmark_Report,
    result: Benchmark_Result,
) -> bool {
    if len(result.benchmark_id) == 0 {
        log_error("RESULTS", "Benchmark ID cannot be empty")
        return false
    }

    append(&report.results, result)
    return true
}

// ==========================================
// RESULT COUNTING
// ==========================================

results_count :: proc(report: ^Benchmark_Report) -> int {
    return len(report.results)
}

results_count_status :: proc(
    report: ^Benchmark_Report,
    status: Benchmark_Status,
) -> int {
    count := 0

    for result in report.results {
        if result.status == status {
            count += 1
        }
    }

    return count
}

// ==========================================
// STATUS NAMES
// ==========================================

benchmark_status_string :: proc(status: Benchmark_Status) -> string {
    switch status {
    case .PENDING:   return "Pending"
    case .RUNNING:   return "Running"
    case .COMPLETED: return "Completed"
    case .FAILED:    return "Failed"
    case .SKIPPED:   return "Skipped"
    }

    return "Unknown"
}

// ==========================================
// RESULT DISPLAY
// ==========================================

results_print :: proc(report: ^Benchmark_Report) {
    fmt.println("PCBench Results")
    fmt.println("================")

    for result in report.results {
        fmt.printf(
            "%s | %s | %.3f | %.3f ms\n",
            result.benchmark_name,
            benchmark_status_string(result.status),
            result.score,
            result.duration_ms,
        )
    }

    fmt.printf("\nTotal benchmarks: %d\n", len(report.results))
}
