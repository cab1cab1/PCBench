#define PCBENCH_BRIDGE_BUILD

#include "bridge_internal.h"

void PCBENCH_API PCBENCH_CALL pcbench_bridge_emit_event(
    pcbench_bridge *bridge,
    pcbench_event_type type,
    pcbench_string payload
) {
    if (!bridge || !bridge->initialized) {
        return;
    }

    if (type < PCBENCH_EVENT_LOG ||
        type > PCBENCH_EVENT_RESULT) {
        return;
    }

    if (payload.length > 0 && !payload.data) {
        return;
    }

    if (!bridge->host.emit_event) {
        return;
    }

    bridge->host.emit_event(
        bridge->host.user_data,
        type,
        payload
    );
}

void PCBENCH_API PCBENCH_CALL pcbench_bridge_log(
    pcbench_bridge *bridge,
    pcbench_log_level level,
    pcbench_string message
) {
    if (!bridge || !bridge->initialized) {
        return;
    }

    if (level < PCBENCH_LOG_DEBUG ||
        level > PCBENCH_LOG_ERROR) {
        return;
    }

    if (message.length > 0 && !message.data) {
        return;
    }

    if (!bridge->host.log) {
        return;
    }

    bridge->host.log(
        bridge->host.user_data,
        level,
        message
    );
}
