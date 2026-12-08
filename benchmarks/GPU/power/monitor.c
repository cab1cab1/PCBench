#include <nvml.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define SAMPLE_COUNT 10
#define SAMPLE_INTERVAL 1

extern uint64_t read_timestamp(void);

int main(void) {
    nvmlReturn_t result = nvmlInit();

    if (result != NVML_SUCCESS) {
        fprintf(stderr, "NVML initialization failed: %s\n",
                nvmlErrorString(result));
        return EXIT_FAILURE;
    }

    unsigned int count = 0;

    result = nvmlDeviceGetCount(&count);

    if (result != NVML_SUCCESS || count == 0) {
        fprintf(stderr, "No NVIDIA GPU found.\n");
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    nvmlDevice_t device;

    result = nvmlDeviceGetHandleByIndex(0, &device);

    if (result != NVML_SUCCESS) {
        fprintf(stderr, "GPU handle failed: %s\n",
                nvmlErrorString(result));
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    char name[NVML_DEVICE_NAME_BUFFER_SIZE] = {0};

    if (nvmlDeviceGetName(device, name, sizeof(name)) != NVML_SUCCESS) {
        snprintf(name, sizeof(name), "Unknown NVIDIA GPU");
    }

    printf("{\n");
    printf("  \"benchmark\": \"GPU Power Monitor\",\n");
    printf("  \"category\": \"GPU\",\n");
    printf("  \"device\": \"%s\",\n", name);
    printf("  \"samples\": [\n");

    for (unsigned int i = 0; i < SAMPLE_COUNT; i++) {
        unsigned int power_mw = 0;
        uint64_t timestamp = read_timestamp();

        nvmlReturn_t power_result =
            nvmlDeviceGetPowerUsage(device, &power_mw);

        printf("    {\n");
        printf("      \"sample\": %u,\n", i + 1);
        printf("      \"timestamp\": %" PRIu64 ",\n", timestamp);

        if (power_result == NVML_SUCCESS) {
            printf("      \"power_watts\": %.3f\n",
                   power_mw / 1000.0);
        } else {
            printf("      \"power_watts\": null\n");
        }

        printf("    }%s\n", i == SAMPLE_COUNT - 1 ? "" : ",");

        sleep(SAMPLE_INTERVAL);
    }

    printf("  ]\n");
    printf("}\n");

    nvmlShutdown();
    return EXIT_SUCCESS;
}
