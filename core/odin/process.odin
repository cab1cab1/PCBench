package main

import "core:os"
import "core:fmt"

// ==========================================
// PCBENCH CORE — PROCESS MANAGEMENT
// ==========================================

Process_Result :: struct {
    exit_code: i32,
    successful: bool,
    output: string,
}

// ==========================================
// PROCESS EXECUTION
// ==========================================

process_run :: proc(
    executable: string,
    arguments: []string,
) -> (Process_Result, bool) {

    if len(executable) == 0 {
        log_error("PROCESS", "Executable path is empty")
        return {}, false
    }

    command := make(os.Process_Desc)
    command.command = executable
    command.args = arguments

    process := os.process_start(&command)

    if process == nil {
        log_error("PROCESS", "Failed to start process")
        return {}, false
    }

    exit_code := os.process_wait(process)

    result := Process_Result{
        exit_code = exit_code,
        successful = exit_code == 0,
    }

    os.process_destroy(process)

    return result, true
}

// ==========================================
// PROCESS STATUS
// ==========================================

process_successful :: proc(result: Process_Result) -> bool {
    return result.successful
}

// ==========================================
// PROCESS REPORTING
// ==========================================

process_report :: proc(result: Process_Result) {
    if result.successful {
        log_info("PROCESS", "Benchmark process completed successfully")
    } else {
        fmt.printf(
            "Benchmark process failed with exit code: %d\n",
            result.exit_code,
        )
    }
}
