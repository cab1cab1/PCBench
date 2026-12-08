package main

import "core:os"
import "core:fmt"

// ==========================================
// PCBENCH CORE — PATH MANAGEMENT
// ==========================================

PCBench_Paths :: struct {
    root: string,

    config: string,
    logs: string,
    results: string,
    adapters: string,
    temporary: string,
}

// ==========================================
// PATH JOINING
// ==========================================

// Joins two path components using the current platform separator.
// This helper handles one separator at the joining boundary.
path_join :: proc(a, b: string) -> string {
    if len(a) == 0 {
        return b
    }

    if len(b) == 0 {
        return a
    }

    separator := string(os.PATH_SEPARATOR)

    if a[len(a)-1] == os.PATH_SEPARATOR {
        if b[0] == os.PATH_SEPARATOR {
            return a + b[1:]
        }

        return a + b
    }

    if b[0] == os.PATH_SEPARATOR {
        return a + b
    }

    return a + separator + b
}

// ==========================================
// DIRECTORY CREATION
// ==========================================

path_create_directory :: proc(path: string) -> bool {
    if len(path) == 0 {
        return false
    }

    err := os.make_directory(path)

    if err != nil {
        // The directory may already exist.
        // Verify it rather than treating every error as success.
        info, stat_err := os.stat(path)

        if stat_err != nil || !info.is_dir {
            return false
        }
    }

    return true
}

// ==========================================
// PATH INITIALIZATION
// ==========================================

paths_init :: proc(root: string) -> (PCBench_Paths, bool) {
    if len(root) == 0 {
        return PCBench_Paths{}, false
    }

    paths := PCBench_Paths {
        root = root,
    }

    paths.config = path_join(root, "config")
    paths.logs = path_join(root, "logs")
    paths.results = path_join(root, "results")
    paths.adapters = path_join(root, "adapters")
    paths.temporary = path_join(root, "temp")

    return paths, true
}

// ==========================================
// CREATE PCBENCH DIRECTORY STRUCTURE
// ==========================================

paths_create_all :: proc(paths: PCBench_Paths) -> bool {
    directories := [?]string {
        paths.root,
        paths.config,
        paths.logs,
        paths.results,
        paths.adapters,
        paths.temporary,
    }

    for directory in directories {
        if !path_create_directory(directory) {
            log_error("PATHS", "Failed to create PCBench directory")
            return false
        }
    }

    return true
}

// ==========================================
// COMMON FILE PATHS
// ==========================================

paths_config_file :: proc(paths: PCBench_Paths) -> string {
    return path_join(paths.config, "pcbench.json")
}

paths_log_file :: proc(paths: PCBench_Paths) -> string {
    return path_join(paths.logs, "pcbench.log")
}

paths_results_file :: proc(paths: PCBench_Paths) -> string {
    return path_join(paths.results, "latest.json")
}

// ==========================================
// PATH DISPLAY
// ==========================================

paths_print :: proc(paths: PCBench_Paths) {
    fmt.println("PCBench Paths")
    fmt.println("=============")

    fmt.printf("Root:      %s\n", paths.root)
    fmt.printf("Config:    %s\n", paths.config)
    fmt.printf("Logs:      %s\n", paths.logs)
    fmt.printf("Results:   %s\n", paths.results)
    fmt.printf("Adapters:  %s\n", paths.adapters)
    fmt.printf("Temporary: %s\n", paths.temporary)
}
