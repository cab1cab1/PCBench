#define CL_TARGET_OPENCL_VERSION 120

#include <CL/cl.h>

#include <stdio.h>
#include <stdlib.h>

static void print_string(
    cl_device_id device,
    cl_device_info property,
    const char *label
) {
    char value[1024] = {0};

    cl_int error = clGetDeviceInfo(
        device,
        property,
        sizeof(value),
        value,
        NULL
    );

    if (error == CL_SUCCESS) {
        printf("\"%s\":\"%s\",", label, value);
    }
}

static void print_number(
    cl_device_id device,
    cl_device_info property,
    const char *label
) {
    cl_ulong value = 0;

    cl_int error = clGetDeviceInfo(
        device,
        property,
        sizeof(value),
        &value,
        NULL
    );

    if (error == CL_SUCCESS) {
        printf("\"%s\":%llu,", label, (unsigned long long)value);
    }
}

int main(void) {
    cl_uint platform_count = 0;

    cl_int error = clGetPlatformIDs(
        0, NULL, &platform_count
    );

    if (error != CL_SUCCESS || platform_count == 0) {
        fprintf(stderr, "No OpenCL platforms found\n");
        return EXIT_FAILURE;
    }

    cl_platform_id *platforms =
        malloc(sizeof(cl_platform_id) * platform_count);

    if (!platforms) {
        fprintf(stderr, "Allocation failed\n");
        return EXIT_FAILURE;
    }

    error = clGetPlatformIDs(
        platform_count, platforms, NULL
    );

    if (error != CL_SUCCESS) {
        fprintf(stderr, "Could not enumerate platforms\n");
        free(platforms);
        return EXIT_FAILURE;
    }

    for (cl_uint i = 0; i < platform_count; i++) {
        cl_uint device_count = 0;

        error = clGetDeviceIDs(
            platforms[i],
            CL_DEVICE_TYPE_GPU,
            0,
            NULL,
            &device_count
        );

        if (error != CL_SUCCESS || device_count == 0) {
            continue;
        }

        cl_device_id *devices =
            malloc(sizeof(cl_device_id) * device_count);

        if (!devices) {
            fprintf(stderr, "Device allocation failed\n");
            free(platforms);
            return EXIT_FAILURE;
        }

        error = clGetDeviceIDs(
            platforms[i],
            CL_DEVICE_TYPE_GPU,
            device_count,
            devices,
            NULL
        );

        if (error != CL_SUCCESS) {
            free(devices);
            continue;
        }

        for (cl_uint j = 0; j < device_count; j++) {
            cl_device_id device = devices[j];

            printf("{");

            print_string(
                device,
                CL_DEVICE_NAME,
                "name"
            );

            print_string(
                device,
                CL_DEVICE_VENDOR,
                "vendor"
            );

            print_string(
                device,
                CL_DRIVER_VERSION,
                "driver_version"
            );

            print_string(
                device,
                CL_DEVICE_VERSION,
                "opencl_version"
            );

            print_number(
                device,
                CL_DEVICE_GLOBAL_MEM_SIZE,
                "global_memory_bytes"
            );

            print_number(
                device,
                CL_DEVICE_MAX_MEM_ALLOC_SIZE,
                "max_allocation_bytes"
            );

            print_number(
                device,
                CL_DEVICE_MAX_COMPUTE_UNITS,
                "compute_units"
            );

            print_number(
                device,
                CL_DEVICE_MAX_WORK_GROUP_SIZE,
                "max_work_group_size"
            );

            printf("\"success\":true}\n");
        }

        free(devices);
    }

    free(platforms);

    return EXIT_SUCCESS;
}