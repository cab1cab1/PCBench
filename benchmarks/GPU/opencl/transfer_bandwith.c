#define CL_TARGET_OPENCL_VERSION 120
#include <CL/cl.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <inttypes.h>

#define BUFFER_SIZE (64ULL * 1024 * 1024)
#define WARMUP_RUNS 2
#define MEASURED_RUNS 7

static void check(cl_int err, const char *operation) {
    if (err != CL_SUCCESS) {
        fprintf(stderr, "%s failed (OpenCL error %d)\n", operation, err);
        exit(EXIT_FAILURE);
    }
}

static int compare_double(const void *a, const void *b) {
    double x = *(const double *)a;
    double y = *(const double *)b;
    return (x > y) - (x < y);
}

static double median(double values[MEASURED_RUNS]) {
    qsort(values, MEASURED_RUNS, sizeof(double), compare_double);
    return values[MEASURED_RUNS / 2];
}

static double transfer_time_ms(cl_event event) {
    cl_ulong start, end;
    check(clGetEventProfilingInfo(
        event, CL_PROFILING_COMMAND_START,
        sizeof(start), &start, NULL
    ), "Read event start");

    check(clGetEventProfilingInfo(
        event, CL_PROFILING_COMMAND_END,
        sizeof(end), &end, NULL
    ), "Read event end");

    return (double)(end - start) / 1.0e6;
}

int main(void) {
    cl_uint platform_count = 0;
    check(clGetPlatformIDs(0, NULL, &platform_count), "Enumerate platforms");

    if (platform_count == 0) {
        fprintf(stderr, "No OpenCL platforms found.\n");
        return EXIT_FAILURE;
    }

    cl_platform_id *platforms =
        malloc(platform_count * sizeof(cl_platform_id));
    if (!platforms) return EXIT_FAILURE;

    check(clGetPlatformIDs(platform_count, platforms, NULL),
          "Get platforms");

    cl_device_id device = NULL;

    for (cl_uint i = 0; i < platform_count && !device; i++) {
        cl_uint count = 0;
        cl_int err = clGetDeviceIDs(
            platforms[i], CL_DEVICE_TYPE_GPU, 0, NULL, &count
        );

        if (err == CL_SUCCESS && count > 0) {
            cl_device_id *devices =
                malloc(count * sizeof(cl_device_id));

            if (!devices) {
                free(platforms);
                return EXIT_FAILURE;
            }

            check(clGetDeviceIDs(
                platforms[i], CL_DEVICE_TYPE_GPU,
                count, devices, NULL
            ), "Get GPU devices");

            device = devices[0];
            free(devices);
        }
    }

    free(platforms);

    if (!device) {
        fprintf(stderr, "No OpenCL GPU device found.\n");
        return EXIT_FAILURE;
    }

    char device_name[256] = {0};
    check(clGetDeviceInfo(
        device, CL_DEVICE_NAME,
        sizeof(device_name), device_name, NULL
    ), "Get device name");

    device_name[sizeof(device_name) - 1] = '\0';

    cl_int err;
    cl_context context = clCreateContext(
        NULL, 1, &device, NULL, NULL, &err
    );
    check(err, "Create context");

    cl_command_queue queue = clCreateCommandQueue(
        context, device, CL_QUEUE_PROFILING_ENABLE, &err
    );
    check(err, "Create command queue");

    unsigned char *host_input = malloc(BUFFER_SIZE);
    unsigned char *host_output = malloc(BUFFER_SIZE);

    if (!host_input || !host_output) {
        fprintf(stderr, "Host memory allocation failed.\n");
        return EXIT_FAILURE;
    }

    for (size_t i = 0; i < BUFFER_SIZE; i++) {
        host_input[i] = (unsigned char)((i * 31u + 17u) & 0xFF);
    }

    cl_mem buffer = clCreateBuffer(
        context, CL_MEM_READ_WRITE,
        BUFFER_SIZE, NULL, &err
    );
    check(err, "Create device buffer");

    double h2d_times[MEASURED_RUNS];
    double d2h_times[MEASURED_RUNS];

    for (int i = 0; i < WARMUP_RUNS + MEASURED_RUNS; i++) {
        cl_event write_event;
        cl_event read_event;

        check(clEnqueueWriteBuffer(
            queue, buffer, CL_TRUE, 0, BUFFER_SIZE,
            host_input, 0, NULL, &write_event
        ), "Host-to-device transfer");

        check(clEnqueueReadBuffer(
            queue, buffer, CL_TRUE, 0, BUFFER_SIZE,
            host_output, 0, NULL, &read_event
        ), "Device-to-host transfer");

        if (i >= WARMUP_RUNS) {
            int index = i - WARMUP_RUNS;
            h2d_times[index] = transfer_time_ms(write_event);
            d2h_times[index] = transfer_time_ms(read_event);
        }

        clReleaseEvent(write_event);
        clReleaseEvent(read_event);
    }

    uint64_t expected = 0;
    uint64_t actual = 0;

    for (size_t i = 0; i < BUFFER_SIZE; i++) {
        expected += host_input[i];
        actual += host_output[i];
    }

    if (expected != actual ||
        memcmp(host_input, host_output, BUFFER_SIZE) != 0) {
        fprintf(stderr, "Transfer validation failed.\n");
        return EXIT_FAILURE;
    }

    double h2d_ms = median(h2d_times);
    double d2h_ms = median(d2h_times);

    double h2d_gbs = (double)BUFFER_SIZE / (h2d_ms * 1.0e6);
    double d2h_gbs = (double)BUFFER_SIZE / (d2h_ms * 1.0e6);

    printf("{\n");
    printf("  \"benchmark\": \"OpenCL Transfer Bandwidth\",\n");
    printf("  \"category\": \"GPU\",\n");
    printf("  \"device\": \"");

    for (const char *p = device_name; *p; p++) {
        if (*p == '"' || *p == '\\') putchar('\\');
        if ((unsigned char)*p >= 32) putchar(*p);
    }

    printf("\",\n");
    printf("  \"buffer_size_bytes\": %llu,\n",
           (unsigned long long)BUFFER_SIZE);
    printf("  \"h2d_gb_per_sec\": %.3f,\n", h2d_gbs);
    printf("  \"d2h_gb_per_sec\": %.3f,\n", d2h_gbs);
    printf("  \"h2d_median_ms\": %.3f,\n", h2d_ms);
    printf("  \"d2h_median_ms\": %.3f,\n", d2h_ms);
    printf("  \"validation\": true\n");
    printf("}\n");

    clReleaseMemObject(buffer);
    clReleaseCommandQueue(queue);
    clReleaseContext(context);
    free(host_input);
    free(host_output);

    return EXIT_SUCCESS;
}
