package main

import "core:encoding/json"
import "core:os"
import "core:fmt"

// ==========================================
// PCBENCH CORE — CONFIGURATION
// ==========================================

PCBench_Config :: struct {
    // General settings
    application_name: string,
    version: string,
    output_directory: string,

    // Benchmark settings
    enable_cpu: bool,
    enable_gpu: bool,
    enable_memory: bool,
    enable_storage: bool,
    enable_network: bool,
    enable_motherboard: bool,

    // Execution settings
    parallel_benchmarks: bool,
    timeout_seconds: u32,

    // Reporting settings
    generate_json: bool,
    generate_text: bool,
    generate_csv: bool,

    // Logging settings
    log_level: string,
    logging_enabled: bool,
}

// ==========================================
// DEFAULT CONFIGURATION
// ==========================================

config_defaults :: proc() -> PCBench_Config {
    return PCBench_Config{
        application_name = "PCBench",
        version = "1.0.0",
        output_directory = "results",

        enable_cpu = true,
        enable_gpu = true,
        enable_memory = true,
        enable_storage = true,
        enable_network = true,
        enable_motherboard = true,

        parallel_benchmarks = false,
        timeout_seconds = 300,

        generate_json = true,
        generate_text = true,
        generate_csv = true,

        log_level = "INFO",
        logging_enabled = true,
    }
}

// ==========================================
// CONFIGURATION LOADING
// ==========================================

config_load :: proc(path: string) -> (PCBench_Config, bool) {
    data, err := os.read_entire_file(path)

    if err != nil {
        log_warning("CONFIG", "Configuration unavailable; using defaults")
        return config_defaults(), false
    }

    config: PCBench_Config
    err = json.unmarshal(string(data), &config)

    if err != nil {
        log_error("CONFIG", "Invalid configuration file")
        return config_defaults(), false
    }

    return config, true
}

// ==========================================
// CONFIGURATION SAVING
// ==========================================

config_save :: proc(
    path: string,
    config: PCBench_Config,
) -> bool {
    data, err := json.marshal(config)

    if err != nil {
        log_error("CONFIG", "Failed to encode configuration")
        return false
    }

    err = os.write_entire_file(path, data)

    if err != nil {
        log_error("CONFIG", "Failed to save configuration")
        return false
    }

    return true
}

// ==========================================
// CONFIGURATION DISPLAY
// ==========================================

config_print :: proc(config: PCBench_Config) {
    fmt.println("PCBench Configuration")
    fmt.println("---------------------")

    fmt.printf("Version: %s\n", config.version)
    fmt.printf("Output: %s\n", config.output_directory)

    fmt.printf("CPU: %v\n", config.enable_cpu)
    fmt.printf("GPU: %v\n", config.enable_gpu)
    fmt.printf("Memory: %v\n", config.enable_memory)
    fmt.printf("Storage: %v\n", config.enable_storage)
    fmt.printf("Network: %v\n", config.enable_network)
    fmt.printf("Motherboard: %v\n", config.enable_motherboard)

    fmt.printf("Parallel: %v\n", config.parallel_benchmarks)
    fmt.printf("Timeout: %d seconds\n", config.timeout_seconds)

    fmt.printf("JSON: %v\n", config.generate_json)
    fmt.printf("Text: %v\n", config.generate_text)
    fmt.printf("CSV: %v\n", config.generate_csv)

    fmt.printf("Log Level: %s\n", config.log_level)
}
