#define PCBENCH_BRIDGE_BUILD

#include "bridge_internal.h"

#include <stdlib.h>
#include <string.h>

static pcbench_module *find_module(
    pcbench_bridge *bridge,
    uint64_t module_id
) {
    if (!bridge || module_id == 0) {
        return NULL;
    }

    for (uint32_t i = 0; i < PCBENCH_MAX_MODULES; i++) {
        pcbench_module *module = &bridge->modules[i];

        if (module->loaded && module->id == module_id) {
            return module;
        }
    }

    return NULL;
}

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_create(
    const pcbench_host_api *host,
    pcbench_bridge **out_bridge
) {
    if (!host || !out_bridge) {
        return PCBENCH_INVALID_ARGUMENT;
    }

    *out_bridge = NULL;

    if (host->abi_version != PCBENCH_ABI_VERSION ||
        host->struct_size < sizeof(pcbench_host_api)) {
        return PCBENCH_ABI_MISMATCH;
    }

    pcbench_bridge *bridge = calloc(1, sizeof(*bridge));

    if (!bridge) {
        return PCBENCH_ERROR;
    }

    bridge->host = *host;
    bridge->next_module_id = 1;
    bridge->initialized = 1;

    *out_bridge = bridge;

    return PCBENCH_OK;
}

PCBENCH_API void PCBENCH_CALL
pcbench_bridge_destroy(pcbench_bridge *bridge) {
    if (!bridge) {
        return;
    }

    for (uint32_t i = 0; i < PCBENCH_MAX_MODULES; i++) {
        pcbench_module *module = &bridge->modules[i];

        if (!module->loaded) {
            continue;
        }

        if (module->api.shutdown) {
            module->api.shutdown(module->context);
        }

        pcbench_loader_close(module->library_handle);
        memset(module, 0, sizeof(*module));
    }

    bridge->module_count = 0;
    bridge->initialized = 0;

    free(bridge);
}

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_load_module(
    pcbench_bridge *bridge,
    pcbench_string path,
    uint64_t *out_module_id
) {
    if (!bridge || !bridge->initialized ||
        !out_module_id || !path.data || path.length == 0) {
        return PCBENCH_INVALID_ARGUMENT;
    }

    *out_module_id = 0;

    if (bridge->module_count >= PCBENCH_MAX_MODULES) {
        return PCBENCH_ERROR;
    }

    pcbench_module *slot = NULL;

    for (uint32_t i = 0; i < PCBENCH_MAX_MODULES; i++) {
        if (!bridge->modules[i].loaded) {
            slot = &bridge->modules[i];
            break;
        }
    }

    if (!slot) {
        return PCBENCH_ERROR;
    }

    void *library_handle = NULL;
    pcbench_module_api api;

    pcbench_status status = pcbench_loader_open(
        path,
        &library_handle,
        &api
    );

    if (status != PCBENCH_OK) {
        return status;
    }

    void *context = NULL;

    status = api.initialize(
        &bridge->host,
        &context
    );

    if (status != PCBENCH_OK) {
        pcbench_loader_close(library_handle);
        return status;
    }

    uint64_t module_id = bridge->next_module_id++;

    if (module_id == 0) {
        module_id = bridge->next_module_id++;
    }

    slot->id = module_id;
    slot->library_handle = library_handle;
    slot->context = context;
    slot->api = api;
    slot->loaded = 1;

    bridge->module_count++;

    *out_module_id = module_id;

    return PCBENCH_OK;
}

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_unload_module(
    pcbench_bridge *bridge,
    uint64_t module_id
) {
    if (!bridge || !bridge->initialized || module_id == 0) {
        return PCBENCH_INVALID_ARGUMENT;
    }

    pcbench_module *module = find_module(bridge, module_id);

    if (!module) {
        return PCBENCH_NOT_FOUND;
    }

    if (module->api.shutdown) {
        module->api.shutdown(module->context);
    }

    pcbench_loader_close(module->library_handle);

    memset(module, 0, sizeof(*module));

    if (bridge->module_count > 0) {
        bridge->module_count--;
    }

    return PCBENCH_OK;
}

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_cancel(
    pcbench_bridge *bridge,
    uint64_t module_id
) {
    if (!bridge || !bridge->initialized || module_id == 0) {
        return PCBENCH_INVALID_ARGUMENT;
    }

    pcbench_module *module = find_module(bridge, module_id);

    if (!module) {
        return PCBENCH_NOT_FOUND;
    }

    if (!module->api.cancel) {
        return PCBENCH_UNSUPPORTED;
    }

    return module->api.cancel(module->context);
}
