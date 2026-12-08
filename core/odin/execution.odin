package main

import "core:fmt"

// ==========================================
// PCBENCH CORE — EXECUTION ENGINE
// ==========================================

Execution_Status :: enum {
    IDLE,
    PREPARING,
    RUNNING,
    SUCCEEDED,
    FAILED,
    CANCELLED,
}

Execution_Record :: struct {
    task_id: string,
    adapter_id: string,
    benchmark_id: string,

    status: Execution_Status,

    started: bool,
    completed: bool,
    successful: bool,

    duration_ms: f64,
    error_message: string,
}

// ==========================================
// EXECUTION ENGINE
// ==========================================

Execution_Engine :: struct {
    records: [dynamic]Execution_Record,

    initialized: bool,
    active_executions: u32,
}

// ==========================================
// INITIALIZATION
// ==========================================

execution_init :: proc(engine: ^Execution_Engine) {
    engine.records = make([dynamic]Execution_Record)
    engine.initialized = true
    engine.active_executions = 0
}

execution_destroy :: proc(engine: ^Execution_Engine) {
    delete(engine.records)

    engine.initialized = false
    engine.active_executions = 0
}

// ==========================================
// EXECUTION REGISTRATION
// ==========================================

execution_register :: proc(
    engine: ^Execution_Engine,
    task_id: string,
    adapter_id: string,
    benchmark_id: string,
) -> bool {
    if !engine.initialized {
        return false
    }

    if len(task_id) == 0 ||
       len(adapter_id) == 0 ||
       len(benchmark_id) == 0 {
        return false
    }

    for record in engine.records {
        if record.task_id == task_id {
            log_warning("EXECUTION", "Duplicate execution rejected")
            return false
        }
    }

    append(&engine.records, Execution_Record {
        task_id = task_id,
        adapter_id = adapter_id,
        benchmark_id = benchmark_id,
        status = .IDLE,
    })

    return true
}

// ==========================================
// EXECUTION LOOKUP
// ==========================================

execution_find :: proc(
    engine: ^Execution_Engine,
    task_id: string,
) -> ^Execution_Record {
    for i in 0..<len(engine.records) {
        if engine.records[i].task_id == task_id {
            return &engine.records[i]
        }
    }

    return nil
}

// ==========================================
// EXECUTION START
// ==========================================

execution_start :: proc(
    engine: ^Execution_Engine,
    registry: ^Adapter_Registry,
    scheduler: ^Benchmark_Scheduler,
    task_id: string,
) -> bool {
    if !engine.initialized {
        return false
    }

    record := execution_find(engine, task_id)

    if record == nil || record.status != .IDLE {
        return false
    }

    adapter := adapter_find(registry, record.adapter_id)

    if adapter == nil ||
       !adapter.enabled ||
       adapter.status != .AVAILABLE {
        record.status = .FAILED
        record.completed = true
        record.error_message = "Adapter is unavailable"
        return false
    }

    if !scheduler_start_task(scheduler, task_id) {
        return false
    }

    record.status = .RUNNING
    record.started = true

    engine.active_executions += 1

    log_info("EXECUTION", "Benchmark execution started")
    return true
}

// ==========================================
// EXECUTION COMPLETION
// ==========================================

execution_finish :: proc(
    engine: ^Execution_Engine,
    scheduler: ^Benchmark_Scheduler,
    task_id: string,
    successful: bool,
    duration_ms: f64,
    error_message: string,
) -> bool {
    record := execution_find(engine, task_id)

    if record == nil || record.status != .RUNNING {
        return false
    }

    if !scheduler_finish_task(scheduler, task_id, successful) {
        return false
    }

    record.completed = true
    record.successful = successful
    record.duration_ms = duration_ms
    record.error_message = error_message

    if successful {
        record.status = .SUCCEEDED
    } else {
        record.status = .FAILED
    }

    if engine.active_executions > 0 {
        engine.active_executions -= 1
    }

    log_info("EXECUTION", "Benchmark execution finished")
    return true
}

// ==========================================
// EXECUTION CANCELLATION
// ==========================================

execution_cancel :: proc(
    engine: ^Execution_Engine,
    scheduler: ^Benchmark_Scheduler,
    task_id: string,
) -> bool {
    record := execution_find(engine, task_id)

    if record == nil || record.status != .RUNNING {
        return false
    }

    if !scheduler_finish_task(scheduler, task_id, false) {
        return false
    }

    record.status = .CANCELLED
    record.completed = true
    record.successful = false
    record.error_message = "Execution cancelled"

    if engine.active_executions > 0 {
        engine.active_executions -= 1
    }

    return true
}

// ==========================================
// EXECUTION STATUS
// ==========================================

execution_status_string :: proc(
    status: Execution_Status,
) -> string {
    switch status {
    case .IDLE:      return "Idle"
    case .PREPARING: return "Preparing"
    case .RUNNING:   return "Running"
    case .SUCCEEDED: return "Succeeded"
    case .FAILED:    return "Failed"
    case .CANCELLED: return "Cancelled"
    }

    return "Unknown"
}

// ==========================================
// EXECUTION DISPLAY
// ==========================================

execution_print :: proc(engine: ^Execution_Engine) {
    fmt.println("PCBench Execution Engine")
    fmt.println("========================")

    for record in engine.records {
        fmt.printf(
            "%s | %s | %s | %.2f ms\n",
            record.task_id,
            record.benchmark_id,
            execution_status_string(record.status),
            record.duration_ms,
        )
    }

    fmt.printf("\nTotal executions: %d\n", len(engine.records))
    fmt.printf("Active executions: %d\n", engine.active_executions)
}
