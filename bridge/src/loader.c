#define PCBENCH_BRIDGE_BUILD

#include "bridge_internal.h"

#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
    #include <windows.h>
#else
    #include <dlfcn.h>
#endif

pcbench_status PCBENCH_CALL pcbench_loader_open(
    pcbench_string path,
    void **out_handle,
    pcbench_module_api *out_api
) {
    if (!path.data ||
        path.length == 0 ||
        path.length > 4095 ||
        !out_handle ||
        !out_api) {
        return PCBENCH_INVALID_ARGUMENT;
    }

    *out_handle = NULL;
    memset(out_api, 0, sizeof(*out_api));

    char *filename = malloc((size_t)path.length + 1);

    if (!filename) {
        return PCBENCH_ERROR;
    }

    memcpy(filename, path.data, (size_t)path.length);
    filename[path.length] = '\0';

#ifdef _WIN32

    HMODULE handle = LoadLibraryA(filename);
    free(filename);

    if (!handle) {
        return PCBENCH_MODULE_ERROR;
    }

    pcbench_get_module_api_fn get_api =
        (pcbench_get_module_api_fn)GetProcAddress(
            handle,
            "pcbench_get_module_api"
        );

    if (!get_api) {
        FreeLibrary(handle);
        return PCBENCH_MODULE_ERROR;
    }

#else

    void *handle = dlopen(filename, RTLD_NOW | RTLD_LOCAL);
    free(filename);

    if (!handle) {
        return PCBENCH_MODULE_ERROR;
    }

    pcbench_get_module_api_fn get_api =
        (pcbench_get_module_api_fn)dlsym(
            handle,
            "pcbench_get_module_api"
        );

    if (!get_api) {
        dlclose(handle);
        return PCBENCH_MODULE_ERROR;
    }

#endif

    out_api->struct_size = sizeof(pcbench_module_api);
    out_api->abi_version = PCBENCH_ABI_VERSION;

    pcbench_status status = get_api(
        PCBENCH_ABI_VERSION,
        out_api
    );

    if (status != PCBENCH_OK ||
        out_api->abi_version != PCBENCH_ABI_VERSION ||
        out_api->struct_size < sizeof(pcbench_module_api) ||
        !out_api->initialize ||
        !out_api->shutdown ||
        !out_api->execute) {

#ifdef _WIN32
        FreeLibrary(handle);
#else
        dlclose(handle);
#endif

        memset(out_api, 0, sizeof(*out_api));

        return status == PCBENCH_OK
            ? PCBENCH_ABI_MISMATCH
            : status;
    }

    *out_handle = (void *)handle;

    return PCBENCH_OK;
}

void PCBENCH_CALL pcbench_loader_close(void *handle) {
    if (!handle) {
        return;
    }

#ifdef _WIN32
    FreeLibrary((HMODULE)handle);
#else
    dlclose(handle);
#endif
}
