package main

import "core:fmt"

// ==========================================
// PCBENCH CORE — SCHEDULER
// ==========================================

Scheduled_Task_Status :: enum {
    QUEUED,
    RUNNING,
    COMPLETED,
    FAILED,
    SKIPPED,
}

Scheduled_Task :: struct {
    task_id: string,
    benchmark_id: string,
    component: string,

    status: Scheduled_Task_Status,
    priority: i32,

    parallel_safe: bool,
}

// ==========================================
// SCHEDULER CONFIGURATION
// ==========================================

Scheduler_Config :: struct {
    allow_parallel: bool,
    maximum_parallel_tasks: u32,
}

// ==========================================
// SCHEDULER
// ==========================================

Benchmark_Scheduler :: struct {
    tasks: [dynamic]Scheduled_Task,
    config: Scheduler_Config,

    active_tasks: u32,
    initialized: bool,
}

// ==========================================
// INITIALIZATION
// ==========================================

scheduler_init :: proc(
    scheduler: ^Benchmark_Scheduler,
    config: Scheduler_Config,
) {
    scheduler.tasks = make([dynamic]Scheduled_Task)
    scheduler.config = config
    scheduler.active_tasks = 0
    scheduler.initialized = true

    if scheduler.config.maximum_parallel_tasks == 0 {
        scheduler.config.maximum_parallel_tasks = 1
    }
}

scheduler_destroy :: proc(scheduler: ^Benchmark_Scheduler) {
    delete(scheduler.tasks)

    scheduler.active_tasks = 0
    scheduler.initialized = false
}

// ==========================================
// TASK REGISTRATION
// ==========================================

scheduler_add_task :: proc(
    scheduler: ^Benchmark_Scheduler,
    task: Scheduled_Task,
) -> bool {
    if !scheduler.initialized {
        log_error("SCHEDULER", "Scheduler is not initialized")
        return false
    }

    if len(task.task_id) == 0 || len(task.benchmark_id) == 0 {
        log_error("SCHEDULER", "Task identifiers cannot be empty")
        return false
    }

    for existing in scheduler.tasks {
        if existing.task_id == task.task_id {
            log_warning("SCHEDULER", "Duplicate task rejected")
            return false
        }
    }

    new_task := task
    new_task.status = .QUEUED

    append(&scheduler.tasks, new_task)

    log_info("SCHEDULER", "Benchmark task queued")
    return true
}

// ==========================================
// TASK LOOKUP
// ==========================================

scheduler_find_task :: proc(
    scheduler: ^Benchmark_Scheduler,
    task_id: string,
) -> ^Scheduled_Task {
    for i in 0..<len(scheduler.tasks) {
        if scheduler.tasks[i].task_id == task_id {
            return &scheduler.tasks[i]
        }
    }

    return nil
}

// ==========================================
// TASK START
// ==========================================

scheduler_start_task :: proc(
    scheduler: ^Benchmark_Scheduler,
    task_id: string,
) -> bool {
    if !scheduler.initialized {
        return false
    }

    task := scheduler_find_task(scheduler, task_id)

    if task == nil || task.status != .QUEUED {
        return false
    }

    if !scheduler.config.allow_parallel {
        if scheduler.active_tasks > 0 {
            return false
        }
    } else {
        if !task.parallel_safe && scheduler.active_tasks > 0 {
            return false
        }

        if scheduler.active_tasks >= scheduler.config.maximum_parallel_tasks {
            return false
        }
    }

    task.status = .RUNNING
    scheduler.active_tasks += 1

    log_info("SCHEDULER", "Benchmark task started")
    return true
}

// ==========================================
// TASK COMPLETION
// ==========================================

scheduler_finish_task :: proc(
    scheduler: ^Benchmark_Scheduler,
    task_id: string,
    successful: bool,
) -> bool {
    task := scheduler_find_task(scheduler, task_id)

    if task == nil || task.status != .RUNNING {
        return false
    }

    if successful {
        task.status = .COMPLETED
    } else {
        task.status = .FAILED
    }

    if scheduler.active_tasks > 0 {
        scheduler.active_tasks -= 1
    }

    return true
}

// ==========================================
// TASK SKIPPING
// ==========================================

scheduler_skip_task :: proc(
    scheduler: ^Benchmark_Scheduler,
    task_id: string,
) -> bool {
    task := scheduler_find_task(scheduler, task_id)

    if task == nil || task.status != .QUEUED {
        return false
    }

    task.status = .SKIPPED
    return true
}

// ==========================================
// TASK COUNTS
// ==========================================

scheduler_count :: proc(
    scheduler: ^Benchmark_Scheduler,
) -> int {
    return len(scheduler.tasks)
}

scheduler_count_status :: proc(
    scheduler: ^Benchmark_Scheduler,
    status: Scheduled_Task_Status,
) -> int {
    count := 0

    for task in scheduler.tasks {
        if task.status == status {
            count += 1
        }
    }

    return count
}

// ==========================================
// TASK STATUS LABELS
// ==========================================

scheduler_status_string :: proc(
    status: Scheduled_Task_Status,
) -> string {
    switch status {
    case .QUEUED:    return "Queued"
    case .RUNNING:   return "Running"
    case .COMPLETED: return "Completed"
    case .FAILED:    return "Failed"
    case .SKIPPED:   return "Skipped"
    }

    return "Unknown"
}

// ==========================================
// SCHEDULER DISPLAY
// ==========================================

scheduler_print :: proc(
    scheduler: ^Benchmark_Scheduler,
) {
    fmt.println("PCBench Scheduler")
    fmt.println("=================")

    for task in scheduler.tasks {
        fmt.printf(
            "%s | %s | %s\n",
            task.task_id,
            task.benchmark_id,
            scheduler_status_string(task.status),
        )
    }

    fmt.printf("\nTotal tasks: %d\n", scheduler_count(scheduler))
    fmt.printf("Active tasks: %d\n", scheduler.active_tasks)
    fmt.printf(
        "Queued tasks: %d\n",
        scheduler_count_status(scheduler, .QUEUED),
    )
}
