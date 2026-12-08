#ifndef PCBENCH_ABI_H
#define PCBENCH_ABI_H

#include <stdint.h>
#include <stddef.h>

/* ABI version */

#define PCBENCH_ABI_VERSION 1

/* Platform exports */

#if defined(_WIN32)
    #if defined(PCBENCH_BRIDGE_BUILD)
        #define PCBENCH_API __declspec(dllexport)
    #else
        #define PCBENCH_API __declspec(dllimport)
    #endif

    #define PCBENCH_CALL __cdecl
#else
    #define PCBENCH_API __attribute__((visibility("default")))
    #define PCBENCH_CALL
#endif

#ifdef __cplusplus
extern "C" {
#endif

/* Status codes */

typedef enum {
    PCBENCH_OK = 0,
    PCBENCH_ERROR = 1,
    PCBENCH_INVALID_ARGUMENT = 2,
    PCBENCH_ABI_MISMATCH = 3,
    PCBENCH_MODULE_ERROR = 4,
    PCBENCH_NOT_INITIALIZED = 5,
    PCBENCH_NOT_FOUND = 6,
    PCBENCH_CANCELLED = 7,
    PCBENCH_UNSUPPORTED = 8
} pcbench_status;

/* Logging levels */

typedef enum {
    PCBENCH_LOG_DEBUG = 0,
    PCBENCH_LOG_INFO = 1,
    PCBENCH_LOG_WARNING = 2,
    PCBENCH_LOG_ERROR = 3
} pcbench_log_level;

/* Event types */

typedef enum {
    PCBENCH_EVENT_LOG = 0,
    PCBENCH_EVENT_PROGRESS = 1,
    PCBENCH_EVENT_BENCHMARK_STARTED = 2,
    PCBENCH_EVENT_BENCHMARK_COMPLETED = 3,
    PCBENCH_EVENT_BENCHMARK_FAILED = 4,
    PCBENCH_EVENT_HARDWARE_DETECTED = 5,
    PCBENCH_EVENT_RESULT = 6
} pcbench_event_type;

/* Non-owning string
 *
 * Strings are borrowed.
 * The receiver must not free or retain the pointer
 * beyond the documented callback lifetime.
 */

typedef struct {
    const char *data;
    uint64_t length;
} pcbench_string;

/* Opaque bridge handle */

typedef struct pcbench_bridge pcbench_bridge;

/* Host callbacks */

typedef void (PCBENCH_CALL *pcbench_log_callback)(
    void *user_data,
    pcbench_log_level level,
    pcbench_string message
);

typedef void (PCBENCH_CALL *pcbench_event_callback)(
    void *user_data,
    pcbench_event_type type,
    pcbench_string payload_json
);

/* Host API provided to modules */

typedef struct {
    uint32_t struct_size;
    uint32_t abi_version;

    void *user_data;

    pcbench_log_callback log;
    pcbench_event_callback emit_event;

} pcbench_host_api;

/* Module execution interface */

typedef struct {
    uint32_t struct_size;
    uint32_t abi_version;

    pcbench_string module_name;

    pcbench_status (PCBENCH_CALL *initialize)(
        const pcbench_host_api *host,
        void **out_context
    );

    void (PCBENCH_CALL *shutdown)(
        void *context
    );

    pcbench_status (PCBENCH_CALL *execute)(
        void *context,
        pcbench_string request_json,
        pcbench_event_callback callback,
        void *user_data
    );

    pcbench_status (PCBENCH_CALL *cancel)(
        void *context
    );

} pcbench_module_api;

/* Required module entry point */

typedef pcbench_status (PCBENCH_CALL *pcbench_get_module_api_fn)(
    uint32_t requested_abi,
    pcbench_module_api *out_api
);

/* Bridge lifecycle */

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_create(
    const pcbench_host_api *host,
    pcbench_bridge **out_bridge
);

PCBENCH_API void PCBENCH_CALL
pcbench_bridge_destroy(
    pcbench_bridge *bridge
);

/* Module management */

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_load_module(
    pcbench_bridge *bridge,
    pcbench_string library_path,
    uint64_t *out_module_id
);

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_unload_module(
    pcbench_bridge *bridge,
    uint64_t module_id
);

/* Execution */

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_execute(
    pcbench_bridge *bridge,
    uint64_t module_id,
    pcbench_string request_json,
    pcbench_event_callback callback,
    void *user_data
);

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_cancel(
    pcbench_bridge *bridge,
    uint64_t module_id
);

/* Internal host event helpers */

PCBENCH_API void PCBENCH_CALL
pcbench_bridge_emit_event(
    pcbench_bridge *bridge,
    pcbench_event_type type,
    pcbench_string payload_json
);

PCBENCH_API void PCBENCH_CALL
pcbench_bridge_log(
    pcbench_bridge *bridge,
    pcbench_log_level level,
    pcbench_string message
);

#ifdef __cplusplus
}
#endif

#endif
