package main

import "core:fmt"
import "core:os"
import "core:encoding/json"

// ==========================================
// PCBENCH CORE — REPORTING
// ==========================================

Report_Format :: enum {
    JSON,
    CSV,
    TEXT,
}

Report_Options :: struct {
    include_system: bool,
    include_failed: bool,
    include_skipped: bool,
}

// ==========================================
// REPORT STATUS
// ==========================================

Report_Result :: struct {
    successful: bool,
    file_path: string,
    error_message: string,
}

// ==========================================
// RESULT FILTERING
// ==========================================

report_should_include :: proc(
    result: Benchmark_Result,
    options: Report_Options,
) -> bool {
    if result.status == .FAILED && !options.include_failed {
        return false
    }

    if result.status == .SKIPPED && !options.include_skipped {
        return false
    }

    return true
}

// ==========================================
// TEXT REPORT GENERATION
// ==========================================

report_generate_text :: proc(
    report: Benchmark_Report,
    options: Report_Options,
) -> string {
    output := fmt.aprintf(
        "PCBench Benchmark Report\n========================\n\n",
    )

    output += fmt.aprintf(
        "Application: %s\nVersion: %s\nRun ID: %s\nTimestamp: %s\n",
        report.application,
        report.version,
        report.run_id,
        report.timestamp,
    )

    output += fmt.aprintf("\nBenchmark Results\n-----------------\n")

    for result in report.results {
        if !report_should_include(result, options) {
            continue
        }

        output += fmt.aprintf(
            "\n%s\nComponent: %s\nLanguage: %s\nStatus: %s\nScore: %.3f\nDuration: %.2f ms\n",
            result.benchmark_name,
            result.component,
            result.language,
            benchmark_status_string(result.status),
            result.score,
            result.duration_ms,
        )

        if len(result.error_message) > 0 {
            output += fmt.aprintf(
                "Error: %s\n",
                result.error_message,
            )
        }
    }

    return output
}

// ==========================================
// CSV FIELD ESCAPING
// ==========================================

report_csv_escape :: proc(value: string) -> string {
    output := "\""

    for character in value {
        if character == '"' {
            output += "\"\""
        } else {
            output += string(character)
        }
    }

    output += "\""
    return output
}

// ==========================================
// CSV REPORT GENERATION
// ==========================================

report_generate_csv :: proc(
    report: Benchmark_Report,
    options: Report_Options,
) -> string {
    output := "benchmark_id,benchmark_name,component,language,status,score,duration_ms,error_message\n"

    for result in report.results {
        if !report_should_include(result, options) {
            continue
        }

        output += fmt.aprintf(
            "%s,%s,%s,%s,%s,%.6f,%.3f,%s\n",
            report_csv_escape(result.benchmark_id),
            report_csv_escape(result.benchmark_name),
            report_csv_escape(result.component),
            report_csv_escape(result.language),
            report_csv_escape(benchmark_status_string(result.status)),
            result.score,
            result.duration_ms,
            report_csv_escape(result.error_message),
        )
    }

    return output
}

// ==========================================
// JSON REPORT GENERATION
// ==========================================

report_generate_json :: proc(
    report: Benchmark_Report,
) -> (string, bool) {
    data, err := json.marshal(report)

    if err != nil {
        return "", false
    }

    return string(data), true
}

// ==========================================
// REPORT FILE WRITING
// ==========================================

report_write_file :: proc(
    path: string,
    contents: string,
) -> Report_Result {
    if len(path) == 0 {
        return Report_Result{
            successful = false,
            error_message = "Output path is empty",
        }
    }

    err := os.write_entire_file(path, transmute([]byte)contents)

    if err != nil {
        return Report_Result{
            successful = false,
            file_path = path,
            error_message = "Could not write report file",
        }
    }

    return Report_Result{
        successful = true,
        file_path = path,
    }
}

// ==========================================
// REPORT EXPORT
// ==========================================

report_export_text :: proc(
    report: Benchmark_Report,
    options: Report_Options,
    path: string,
) -> Report_Result {
    contents := report_generate_text(report, options)
    return report_write_file(path, contents)
}

report_export_csv :: proc(
    report: Benchmark_Report,
    options: Report_Options,
    path: string,
) -> Report_Result {
    contents := report_generate_csv(report, options)
    return report_write_file(path, contents)
}

report_export_json :: proc(
    report: Benchmark_Report,
    path: string,
) -> Report_Result {
    contents, successful := report_generate_json(report)

    if !successful {
        return Report_Result{
            successful = false,
            error_message = "JSON serialization failed",
        }
    }

    return report_write_file(path, contents)
}
