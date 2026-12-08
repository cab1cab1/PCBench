#include <nvml.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define SAMPLE_COUNT 10
#define SAMPLE_INTERVAL 1

extern uint64_t read_timestamp(void);

static void print_sample(
    unsigned int sample,
    nvmlUtilization_t utilization,
    nvmlReturn_t result,
    uint64_t timestamp
) {
    printf("    {\n");
    printf("      \"sample\": %u,\n", sample);
    printf("      \"timestamp\": %" PRIu64 ",\n", timestamp);

    if (result == NVML_SUCCESS) {
        printf("      \"gpu_utilization_percent\": %u,\n",
               utilization.gpu);
        printf("      \"memory_utilization_percent\": %u\n",
               utilization.memory);
    } else {
        printf("      \"gpu_utilization_percent\": null,\n");
        printf("      \"memory_utilization_percent\": null\n");
    }

    printf("    }");
}

int main(void) {
    nvmlReturn_t result = nvmlInit();

    if (result != NVML_SUCCESS) {
        fprintf(stderr, "NVML initialization failed: %s\n",
                nvmlErrorString(result));
        return EXIT_FAILURE;
    }

    unsigned int device_count = 0;

    result = nvmlDeviceGetCount(&device_count);

    if (result != NVML_SUCCESS || device_count == 0) {
        fprintf(stderr, "No NVIDIA GPU found.\n");
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    nvmlDevice_t device;

    result = nvmlDeviceGetHandleByIndex(0, &device);

    if (result != NVML_SUCCESS) {
        fprintf(stderr, "GPU handle error: %s\n",
                nvmlErrorString(result));
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    char name[NVML_DEVICE_NAME_BUFFER_SIZE] = {0};

    result = nvmlDeviceGetName(device, name, sizeof(name));

    if (result != NVML_SUCCESS) {
        snprintf(name, sizeof(name), "Unknown NVIDIA GPU");
    }

    printf("{\n");
    printf("  \"benchmark\": \"GPU Utilization Monitor\",\n");
    printf("  \"category\": \"GPU\",\n");
    printf("  \"device\": \"%s\",\n", name);
    printf("  \"samples\": [\n");

    for (unsigned int i = 0; i < SAMPLE_COUNT; i++) {
        nvmlUtilization_t utilization = {0};

        nvmlReturn_t utilization_result =
            nvmlDeviceGetUtilizationRates(device, &utilization);

        uint64_t timestamp = read_timestamp();

        print_sample(
            i + 1,
            utilization,
            utilization_result,
            timestamp
        );

        printf("%s\n", i == SAMPLE_COUNT - 1 ? "" : ",");

        sleep(SAMPLE_INTERVAL);
    }

    printf("  ]\n");
    printf("}\n");

    nvmlShutdown();
    return EXIT_SUCCESS;
}
