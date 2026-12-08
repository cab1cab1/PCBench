#define CL_TARGET_OPENCL_VERSION 120

#include <CL/cl.h>

#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

#define TEST_SIZE_MB 256

static void check(cl_int error, const char *operation) {
    if (error != CL_SUCCESS) {
        fprintf(stderr, "%s failed: %d\n", operation, error);
        exit(EXIT_FAILURE);
    }
}

int main(void) {
    cl_int error;

    cl_platform_id platform;
    cl_device_id device;

    check(
        clGetPlatformIDs(1, &platform, NULL),
        "Platform discovery"
    );

    check(
        clGetDeviceIDs(
            platform,
            CL_DEVICE_TYPE_GPU,
            1,
            &device,
            NULL
        ),
        "GPU discovery"
    );

    cl_ulong global_memory = 0;
    cl_ulong max_allocation = 0;

    check(
        clGetDeviceInfo(
            device,
            CL_DEVICE_GLOBAL_MEM_SIZE,
            sizeof(global_memory),
            &global_memory,
            NULL
        ),
        "Global memory query"
    );

    check(
        clGetDeviceInfo(
            device,
            CL_DEVICE_MAX_MEM_ALLOC_SIZE,
            sizeof(max_allocation),
            &max_allocation,
            NULL
        ),
        "Maximum allocation query"
    );

    char device_name[256] = {0};

    check(
        clGetDeviceInfo(
            device,
            CL_DEVICE_NAME,
            sizeof(device_name),
            device_name,
            NULL
        ),
        "Device name"
    );

    cl_context context = clCreateContext(
        NULL, 1, &device, NULL, NULL, &error
    );
    check(error, "Context creation");

    size_t requested_size =
        (size_t)TEST_SIZE_MB * 1024 * 1024;

    int allocation_success = 0;

    if ((cl_ulong)requested_size <= max_allocation) {
        cl_mem buffer = clCreateBuffer(
            context,
            CL_MEM_READ_WRITE,
            requested_size,
            NULL,
            &error
        );

        if (error == CL_SUCCESS) {
            allocation_success = 1;
            clReleaseMemObject(buffer);
        }
    }

    printf(
        "{"
        "\"benchmark\":\"GPU Memory Capacity\","
        "\"category\":\"GPU\","
        "\"device\":\"%s\","
        "\"global_memory_bytes\":%llu,"
        "\"max_allocation_bytes\":%llu,"
        "\"test_allocation_bytes\":%zu,"
        "\"allocation_success\":%s,"
        "\"success\":true"
        "}\n",
        device_name,
        (unsigned long long)global_memory,
        (unsigned long long)max_allocation,
        requested_size,
        allocation_success ? "true" : "false"
    );

    clReleaseContext(context);

    return EXIT_SUCCESS;
}