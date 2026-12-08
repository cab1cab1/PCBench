package main

import "core:time"
import "core:fmt"

// ==========================================
// PCBENCH CORE — TIMER
// ==========================================

Benchmark_Timer :: struct {
    start_time: time.Time,
    end_time:   time.Time,
    running:    bool,
    completed:  bool,
}

// ==========================================
// TIMER INITIALIZATION
// ==========================================

timer_create :: proc() -> Benchmark_Timer {
    return Benchmark_Timer{}
}

// ==========================================
// TIMER START
// ==========================================

timer_start :: proc(timer: ^Benchmark_Timer) {
    timer.start_time = time.now()
    timer.end_time = {}
    timer.running = true
    timer.completed = false
}

// ==========================================
// TIMER STOP
// ==========================================

timer_stop :: proc(timer: ^Benchmark_Timer) -> bool {
    if !timer.running {
        return false
    }

    timer.end_time = time.now()
    timer.running = false
    timer.completed = true

    return true
}

// ==========================================
// TIMER RESET
// ==========================================

timer_reset :: proc(timer: ^Benchmark_Timer) {
    timer.start_time = {}
    timer.end_time = {}
    timer.running = false
    timer.completed = false
}

// ==========================================
// ELAPSED TIME
// ==========================================

timer_elapsed :: proc(timer: ^Benchmark_Timer) -> time.Duration {
    if timer.running {
        return time.duration_between(timer.start_time, time.now())
    }

    if timer.completed {
        return time.duration_between(timer.start_time, timer.end_time)
    }

    return 0
}

// ==========================================
// TIME CONVERSION
// ==========================================

timer_elapsed_seconds :: proc(timer: ^Benchmark_Timer) -> f64 {
    elapsed := timer_elapsed(timer)
    return f64(elapsed) / f64(time.Second)
}

timer_elapsed_milliseconds :: proc(timer: ^Benchmark_Timer) -> f64 {
    elapsed := timer_elapsed(timer)
    return f64(elapsed) / f64(time.Millisecond)
}

timer_elapsed_microseconds :: proc(timer: ^Benchmark_Timer) -> f64 {
    elapsed := timer_elapsed(timer)
    return f64(elapsed) / f64(time.Microsecond)
}

// ==========================================
// TIMER REPORTING
// ==========================================

timer_report :: proc(timer: ^Benchmark_Timer) {
    if !timer.completed {
        log_warning("TIMER", "Timer has not completed")
        return
    }

    fmt.printf(
        "Elapsed time: %.6f seconds\n",
        timer_elapsed_seconds(timer),
    )
}
