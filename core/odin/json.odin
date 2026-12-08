package main

import "core:encoding/json"
import "core:fmt"

// ==========================================
// PCBENCH CORE — JSON
// ==========================================

// Standard JSON value types.
JSON_Value_Type :: enum {
    NULL,
    BOOLEAN,
    NUMBER,
    STRING,
    ARRAY,
    OBJECT,
}

// ==========================================
// JSON ENCODING
// ==========================================

json_encode :: proc(value: $T) -> (string, bool) {
    encoded, err := json.marshal(value)

    if err != nil {
        log_error("JSON", "Failed to encode JSON data")
        return "", false
    }

    return string(encoded), true
}

// ==========================================
// JSON DECODING
// ==========================================

json_decode :: proc(
    data: string,
    result: ^$T,
) -> bool {
    err := json.unmarshal(data, result)

    if err != nil {
        log_error("JSON", "Failed to decode JSON data")
        return false
    }

    return true
}

// ==========================================
// JSON FILE OUTPUT
// ==========================================

json_write_file :: proc(path: string, data: string) -> bool {
    if len(path) == 0 {
        log_error("JSON", "Cannot write JSON to an empty path")
        return false
    }

    if len(data) == 0 {
        log_warning("JSON", "Attempting to write empty JSON data")
    }

    err := os.write_entire_file(path, transmute([]byte)data)

    if err != nil {
        log_error("JSON", "Failed to write JSON file")
        return false
    }

    return true
}

// ==========================================
// JSON FILE INPUT
// ==========================================

json_read_file :: proc(path: string) -> (string, bool) {
    if len(path) == 0 {
        log_error("JSON", "Cannot read JSON from an empty path")
        return "", false
    }

    data, err := os.read_entire_file(path)

    if err != nil {
        log_error("JSON", "Failed to read JSON file")
        return "", false
    }

    return string(data), true
}

// ==========================================
// JSON VALIDATION
// ==========================================

json_validate :: proc(data: string) -> bool {
    value, err := json.unmarshal(data)

    if err != nil {
        log_error("JSON", "Invalid JSON document")
        return false
    }

    return true
}

// ==========================================
// JSON TEST
// ==========================================

json_test :: proc() {
    Test_Data :: struct {
        benchmark: string,
        version: string,
        successful: bool,
    }

    test := Test_Data{
        benchmark = "PCBench",
        version = "1.0.0",
        successful = true,
    }

    encoded, success := json_encode(test)

    if success {
        fmt.println(encoded)
    }
}
