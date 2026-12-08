#define PCBENCH_BRIDGE_BUILD

#include "bridge_internal.h"

static pcbench_module *find_dispatch_module(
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

static int valid_string(pcbench_string value) {
    return value.data != NULL && value.length > 0;
}

PCBENCH_API pcbench_status PCBENCH_CALL
pcbench_bridge_execute(
    pcbench_bridge *bridge,
    uint64_t module_id,
    pcbench_string request,
    pcbench_event_callback callback,
    void *user_data
) {
    if (!bridge || !bridge->initialized ||
        !valid_string(request)) {
        return PCBENCH_INVALID_ARGUMENT;
    }

    pcbench_module *module =
        find_dispatch_module(bridge, module_id);

    if (!module) {
        return PCBENCH_NOT_FOUND;
    }

    if (!module->api.execute) {
        return PCBENCH_UNSUPPORTED;
    }

    /*
     * Request data is borrowed for the duration of this call.
     * The module must not retain the request pointer.
     *
     * The callback and user_data must not be retained after
     * synchronous execution returns.
     */

    return module->api.execute(
        module->context,
        request,
        callback,
        user_data
    );
}
