#ifndef PCBENCH_BRIDGE_INTERNAL_H
#define PCBENCH_BRIDGE_INTERNAL_H

#include "pcbench_abi.h"

#include <stdint.h>

#define PCBENCH_MAX_MODULES 128

typedef struct {
    uint64_t id;

    void *library_handle;
    void *context;

    pcbench_module_api api;

    int loaded;
} pcbench_module;

struct pcbench_bridge {
    pcbench_host_api host;

    pcbench_module modules[PCBENCH_MAX_MODULES];

    uint64_t next_module_id;
    uint32_t module_count;

    int initialized;
};

/* Dynamic library operations */

pcbench_status PCBENCH_CALL pcbench_loader_open(
    pcbench_string path,
    void **out_handle,
    pcbench_module_api *out_api
);

void PCBENCH_CALL pcbench_loader_close(void *handle);

#endif
