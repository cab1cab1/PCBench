package main

import "core:fmt"
import "core:time"

// ==========================================
// PCBENCH CORE — LOGGING
// ==========================================

Log_Level :: enum {
    DEBUG,
    INFO,
    WARNING,
    ERROR,
    CRITICAL,
}

// Minimum severity displayed.
minimum_log_level: Log_Level = .INFO

// Enable or disable logging.
logging_enabled: bool = true

// ==========================================
// LOG LEVEL NAMES
// ==========================================

log_level_string :: proc(level: Log_Level) -> string {
    switch level {
    case .DEBUG:
        return "DEBUG"
    case .INFO:
        return "INFO"
    case .WARNING:
        return "WARNING"
    case .ERROR:
        return "ERROR"
    case .CRITICAL:
        return "CRITICAL"
    }

    return "UNKNOWN"
}

// ==========================================
// LOG CONFIGURATION
// ==========================================

set_log_level :: proc(level: Log_Level) {
    minimum_log_level = level
}

set_logging_enabled :: proc(enabled: bool) {
    logging_enabled = enabled
}

// ==========================================
// LOG OUTPUT
// ==========================================

log_message :: proc(level: Log_Level, source: string, message: string) {
    if !logging_enabled {
        return
    }

    if level < minimum_log_level {
        return
    }

    timestamp := time.now()

    fmt.printf(
        "[%v] [%s] [%s] %s\n",
        timestamp,
        log_level_string(level),
        source,
        message,
    )
}

// ==========================================
// CONVENIENCE FUNCTIONS
// ==========================================

log_debug :: proc(source: string, message: string) {
    log_message(.DEBUG, source, message)
}

log_info :: proc(source: string, message: string) {
    log_message(.INFO, source, message)
}

log_warning :: proc(source: string, message: string) {
    log_message(.WARNING, source, message)
}

log_error :: proc(source: string, message: string) {
    log_message(.ERROR, source, message)
}

log_critical :: proc(source: string, message: string) {
    log_message(.CRITICAL, source, message)
}
