#include <nvml.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define SAMPLE_COUNT 10
#define SAMPLE_INTERVAL 1

extern uint64_t read_timestamp(void);

typedef struct {
    unsigned int graphics;
    unsigned int memory;
} ClockSample;

static void print_clock(const char *name, unsigned int value,
                        nvmlReturn_t result) {
    if (result == NVML_SUCCESS)
        printf("\"%s\": %u", name, value);
    else
        printf("\"%s\": null", name);
}

int main(void) {
    if (nvmlInit() != NVML_SUCCESS) {
        fprintf(stderr, "NVML initialization failed.\n");
        return EXIT_FAILURE;
    }

    unsigned int count = 0;

    if (nvmlDeviceGetCount(&count) != NVML_SUCCESS || count == 0) {
        fprintf(stderr, "No NVIDIA GPU found.\n");
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    nvmlDevice_t device;

    if (nvmlDeviceGetHandleByIndex(0, &device) != NVML_SUCCESS) {
        fprintf(stderr, "Could not access GPU.\n");
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    char name[NVML_DEVICE_NAME_BUFFER_SIZE] = {0};

    if (nvmlDeviceGetName(device, name, sizeof(name)) != NVML_SUCCESS)
        snprintf(name, sizeof(name), "Unknown NVIDIA GPU");

    ClockSample samples[SAMPLE_COUNT];

    unsigned int graphics_min = ~0u;
    unsigned int graphics_max = 0;
    unsigned int memory_min = ~0u;
    unsigned int memory_max = 0;

    unsigned long long graphics_sum = 0;
    unsigned long long memory_sum = 0;
    unsigned int graphics_valid = 0;
    unsigned int memory_valid = 0;

    printf("{\n");
    printf("  \"benchmark\": \"GPU Clock Monitor\",\n");
    printf("  \"category\": \"GPU\",\n");
    printf("  \"device\": \"%s\",\n", name);
    printf("  \"samples\": [\n");

    for (unsigned int i = 0; i < SAMPLE_COUNT; i++) {
        uint64_t timestamp = read_timestamp();

        nvmlReturn_t graphics_result =
            nvmlDeviceGetClockInfo(
                device, NVML_CLOCK_GRAPHICS, &samples[i].graphics
            );

        nvmlReturn_t memory_result =
            nvmlDeviceGetClockInfo(
                device, NVML_CLOCK_MEM, &samples[i].memory
            );

        printf("    {\n");
        printf("      \"sample\": %u,\n", i + 1);
        printf("      \"timestamp\": %" PRIu64 ",\n", timestamp);
        printf("      ");

        print_clock("graphics_clock_mhz",
                    samples[i].graphics, graphics_result);

        printf(",\n      ");

        print_clock("memory_clock_mhz",
                    samples[i].memory, memory_result);

        printf("\n    }%s\n", i == SAMPLE_COUNT - 1 ? "" : ",");

        if (graphics_result == NVML_SUCCESS) {
            unsigned int value = samples[i].graphics;
            if (value < graphics_min) graphics_min = value;
            if (value > graphics_max) graphics_max = value;
            graphics_sum += value;
            graphics_valid++;
        }

        if (memory_result == NVML_SUCCESS) {
            unsigned int value = samples[i].memory;
            if (value < memory_min) memory_min = value;
            if (value > memory_max) memory_max = value;
            memory_sum += value;
            memory_valid++;
        }

        sleep(SAMPLE_INTERVAL);
    }

    printf("  ],\n");
    printf("  \"summary\": {\n");

    if (graphics_valid) {
        printf("    \"graphics_min_mhz\": %u,\n", graphics_min);
        printf("    \"graphics_max_mhz\": %u,\n", graphics_max);
        printf("    \"graphics_average_mhz\": %.2f,\n",
               (double)graphics_sum / graphics_valid);
    } else {
        printf("    \"graphics_min_mhz\": null,\n");
        printf("    \"graphics_max_mhz\": null,\n");
        printf("    \"graphics_average_mhz\": null,\n");
    }

    if (memory_valid) {
        printf("    \"memory_min_mhz\": %u,\n", memory_min);
        printf("    \"memory_max_mhz\": %u,\n", memory_max);
        printf("    \"memory_average_mhz\": %.2f\n",
               (double)memory_sum / memory_valid);
    } else {
        printf("    \"memory_min_mhz\": null,\n");
        printf("    \"memory_max_mhz\": null,\n");
        printf("    \"memory_average_mhz\": null\n");
    }

    printf("  }\n");
    printf("}\n");

    nvmlShutdown();
    return EXIT_SUCCESS;
}
