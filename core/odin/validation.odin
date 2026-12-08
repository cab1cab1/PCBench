package main

// ==========================================
// PCBENCH CORE — VALIDATION
// ==========================================

Validation_Result :: struct {
    valid: bool,
    message: string,
}

// ==========================================
// GENERAL STRING VALIDATION
// ==========================================

validation_string :: proc(value: string) -> bool {
    return len(value) > 0
}

validation_string_pair :: proc(
    first: string,
    second: string,
) -> bool {
    return validation_string(first) &&
           validation_string(second)
}

// ==========================================
// ADAPTER VALIDATION
// ==========================================

validation_adapter :: proc(
    adapter: Benchmark_Adapter,
) -> Validation_Result {
    if !validation_string(adapter.adapter_id) {
        return Validation_Result{
            valid = false,
            message = "Adapter ID is missing",
        }
    }

    if !validation_string(adapter.adapter_name) {
        return Validation_Result{
            valid = false,
            message = "Adapter name is missing",
        }
    }

    if !validation_string(adapter.language) {
        return Validation_Result{
            valid = false,
            message = "Programming language is missing",
        }
    }

    if !validation_string(adapter.component) {
        return Validation_Result{
            valid = false,
            message = "Hardware component is missing",
        }
    }

    if !validation_string(adapter.executable) {
        return Validation_Result{
            valid = false,
            message = "Executable path is missing",
        }
    }

    return Validation_Result{
        valid = true,
        message = "Adapter is valid",
    }
}

// ==========================================
// BENCHMARK TASK VALIDATION
// ==========================================

validation_task :: proc(
    task: Scheduled_Task,
) -> Validation_Result {
    if !validation_string(task.task_id) {
        return Validation_Result{
            valid = false,
            message = "Task ID is missing",
        }
    }

    if !validation_string(task.benchmark_id) {
        return Validation_Result{
            valid = false,
            message = "Benchmark ID is missing",
        }
    }

    if !validation_string(task.component) {
        return Validation_Result{
            valid = false,
            message = "Benchmark component is missing",
        }
    }

    if task.priority < 0 {
        return Validation_Result{
            valid = false,
            message = "Task priority cannot be negative",
        }
    }

    return Validation_Result{
        valid = true,
        message = "Benchmark task is valid",
    }
}

// ==========================================
// BENCHMARK RESULT VALIDATION
// ==========================================

validation_result :: proc(
    result: Benchmark_Result,
) -> Validation_Result {
    if !validation_string(result.benchmark_id) {
        return Validation_Result{
            valid = false,
            message = "Result benchmark ID is missing",
        }
    }

    if !validation_string(result.benchmark_name) {
        return Validation_Result{
            valid = false,
            message = "Result benchmark name is missing",
        }
    }

    if result.duration_ms < 0 {
        return Validation_Result{
            valid = false,
            message = "Benchmark duration cannot be negative",
        }
    }

    if result.status == .COMPLETED && !result.successful {
        return Validation_Result{
            valid = false,
            message = "Completed result must be successful",
        }
    }

    if result.status == .FAILED && result.successful {
        return Validation_Result{
            valid = false,
            message = "Failed result cannot be successful",
        }
    }

    return Validation_Result{
        valid = true,
        message = "Benchmark result is valid",
    }
}

// ==========================================
// HARDWARE DEVICE VALIDATION
// ==========================================

validation_hardware :: proc(
    device: Hardware_Device,
) -> Validation_Result {
    if !validation_string(device.name) {
        return Validation_Result{
            valid = false,
            message = "Hardware device name is missing",
        }
    }

    if device.category == .UNKNOWN {
        return Validation_Result{
            valid = false,
            message = "Hardware device category is unknown",
        }
    }

    return Validation_Result{
        valid = true,
        message = "Hardware device is valid",
    }
}

// ==========================================
// STORAGE DEVICE VALIDATION
// ==========================================

validation_storage :: proc(
    device: Storage_Device,
) -> Validation_Result {
    if !validation_string(device.name) {
        return Validation_Result{
            valid = false,
            message = "Storage device name is missing",
        }
    }

    if device.capacity_bytes == 0 {
        return Validation_Result{
            valid = false,
            message = "Storage capacity is zero or unavailable",
        }
    }

    return Validation_Result{
        valid = true,
        message = "Storage device is valid",
    }
}

// ==========================================
// VALIDATION REPORTING
// ==========================================

validation_report :: proc(
    result: Validation_Result,
    source: string,
) {
    if result.valid {
        log_debug("VALIDATION", source + ": " + result.message)
    } else {
        log_warning("VALIDATION", source + ": " + result.message)
    }
}
