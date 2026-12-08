#include <nvml.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define SAMPLE_COUNT 10
#define SAMPLE_INTERVAL 1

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
        fprintf(stderr, "No supported NVIDIA GPUs found.\n");
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    nvmlDevice_t device;
    result = nvmlDeviceGetHandleByIndex(0, &device);

    if (result != NVML_SUCCESS) {
        fprintf(stderr, "Could not access GPU: %s\n",
                nvmlErrorString(result));
        nvmlShutdown();
        return EXIT_FAILURE;
    }

    char name[NVML_DEVICE_NAME_BUFFER_SIZE];
    result = nvmlDeviceGetName(device, name, sizeof(name));

    if (result != NVML_SUCCESS) {
        snprintf(name, sizeof(name), "Unknown NVIDIA GPU");
    }

    printf("{\n");
    printf("  \"benchmark\": \"GPU Thermal Monitor\",\n");
    printf("  \"category\": \"GPU\",\n");
    printf("  \"device\": \"%s\",\n", name);
    printf("  \"samples\": [\n");

    for (int i = 0; i < SAMPLE_COUNT; i++) {
        unsigned int temperature = 0;
        unsigned int clock = 0;
        unsigned int fan = 0;
        unsigned int power = 0;

        nvmlReturn_t temp_result =
            nvmlDeviceGetTemperature(
                device, NVML_TEMPERATURE_GPU, &temperature
            );

        nvmlReturn_t clock_result =
            nvmlDeviceGetClockInfo(
                device, NVML_CLOCK_GRAPHICS, &clock
            );

        nvmlReturn_t fan_result =
            nvmlDeviceGetFanSpeed(device, &fan);

        nvmlReturn_t power_result =
            nvmlDeviceGetPowerUsage(device, &power);

        printf("    {\n");
        printf("      \"sample\": %d,\n", i + 1);

        if (temp_result == NVML_SUCCESS)
            printf("      \"temperature_c\": %u,\n", temperature);
        else
            printf("      \"temperature_c\": null,\n");

        if (clock_result == NVML_SUCCESS)
            printf("      \"graphics_clock_mhz\": %u,\n", clock);
        else
            printf("      \"graphics_clock_mhz\": null,\n");

        if (fan_result == NVML_SUCCESS)
            printf("      \"fan_percent\": %u,\n", fan);
        else
            printf("      \"fan_percent\": null,\n");

        if (power_result == NVML_SUCCESS)
            printf("      \"power_watts\": %.2f\n", power / 1000.0);
        else
            printf("      \"power_watts\": null\n");

        printf("    }%s\n", i == SAMPLE_COUNT - 1 ? "" : ",");

        sleep(SAMPLE_INTERVAL);
    }

    printf("  ]\n");
    printf("}\n");

    nvmlShutdown();
    return EXIT_SUCCESS;
}