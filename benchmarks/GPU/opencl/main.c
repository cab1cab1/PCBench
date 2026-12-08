#define CL_TARGET_OPENCL_VERSION 120

#include <CL/cl.h>

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define WORK_ITEMS 262144
#define ITERATIONS 512

static void check(cl_int error, const char *operation) {
    if (error != CL_SUCCESS) {
        fprintf(stderr, "%s failed: %d\n", operation, error);
        exit(EXIT_FAILURE);
    }
}

static char *load_file(const char *path) {
    FILE *file = fopen(path, "rb");

    if (!file) {
        perror("Could not open kernel.cl");
        exit(EXIT_FAILURE);
    }

    fseek(file, 0, SEEK_END);
    long size = ftell(file);
    rewind(file);

    if (size < 0) {
        fprintf(stderr, "Could not determine kernel size\n");
        exit(EXIT_FAILURE);
    }

    char *source = malloc((size_t)size + 1);

    if (!source) {
        fprintf(stderr, "Memory allocation failed\n");
        exit(EXIT_FAILURE);
    }

    size_t read = fread(source, 1, (size_t)size, file);
    source[read] = '\0';

    fclose(file);
    return source;
}

int main(void) {
    cl_int error;

    cl_uint platform_count = 0;
    check(
        clGetPlatformIDs(0, NULL, &platform_count),
        "clGetPlatformIDs"
    );

    if (platform_count == 0) {
        fprintf(stderr, "No OpenCL platforms found\n");
        return EXIT_FAILURE;
    }

    cl_platform_id *platforms =
        malloc(sizeof(cl_platform_id) * platform_count);

    check(
        clGetPlatformIDs(platform_count, platforms, NULL),
        "clGetPlatformIDs"
    );

    cl_device_id device = NULL;

    for (cl_uint i = 0; i < platform_count; i++) {
        error = clGetDeviceIDs(
            platforms[i],
            CL_DEVICE_TYPE_GPU,
            1,
            &device,
            NULL
        );

        if (error == CL_SUCCESS) {
            break;
        }

        device = NULL;
    }

    free(platforms);

    if (!device) {
        fprintf(stderr, "No OpenCL GPU device found\n");
        return EXIT_FAILURE;
    }

    char device_name[256] = {0};

    check(
        clGetDeviceInfo(
            device,
            CL_DEVICE_NAME,
            sizeof(device_name),
            device_name,
            NULL
        ),
        "clGetDeviceInfo"
    );

    cl_context context = clCreateContext(
        NULL, 1, &device, NULL, NULL, &error
    );
    check(error, "clCreateContext");

    cl_command_queue queue = clCreateCommandQueue(
        context,
        device,
        CL_QUEUE_PROFILING_ENABLE,
        &error
    );
    check(error, "clCreateCommandQueue");

    char *source = load_file("kernel.cl");
    const char *sources[] = {source};

    cl_program program = clCreateProgramWithSource(
        context, 1, sources, NULL, &error
    );
    check(error, "clCreateProgramWithSource");

    free(source);

    error = clBuildProgram(program, 1, &device, NULL, NULL, NULL);

    if (error != CL_SUCCESS) {
        size_t log_size = 0;

        clGetProgramBuildInfo(
            program, device, CL_PROGRAM_BUILD_LOG,
            0, NULL, &log_size
        );

        char *log = malloc(log_size + 1);

        if (log) {
            clGetProgramBuildInfo(
                program, device, CL_PROGRAM_BUILD_LOG,
                log_size, log, NULL
            );

            log[log_size] = '\0';
            fprintf(stderr, "Kernel build error:\n%s\n", log);
            free(log);
        }

        return EXIT_FAILURE;
    }

    cl_kernel kernel = clCreateKernel(
        program, "integer_compute", &error
    );
    check(error, "clCreateKernel");

    size_t buffer_size = WORK_ITEMS * sizeof(cl_uint);

    cl_mem output_buffer = clCreateBuffer(
        context,
        CL_MEM_WRITE_ONLY,
        buffer_size,
        NULL,
        &error
    );
    check(error, "clCreateBuffer");

    cl_uint iterations = ITERATIONS;

    check(
        clSetKernelArg(kernel, 0, sizeof(cl_mem), &output_buffer),
        "clSetKernelArg"
    );

    check(
        clSetKernelArg(kernel, 1, sizeof(iterations), &iterations),
        "clSetKernelArg"
    );

    size_t global_size = WORK_ITEMS;
    size_t local_size = 64;

    cl_event event;

    check(
        clEnqueueNDRangeKernel(
            queue,
            kernel,
            1,
            NULL,
            &global_size,
            &local_size,
            0,
            NULL,
            &event
        ),
        "clEnqueueNDRangeKernel"
    );

    check(clWaitForEvents(1, &event), "clWaitForEvents");

    cl_ulong start_time, end_time;

    check(
        clGetEventProfilingInfo(
            event,
            CL_PROFILING_COMMAND_START,
            sizeof(start_time),
            &start_time,
            NULL
        ),
        "Profiling start"
    );

    check(
        clGetEventProfilingInfo(
            event,
            CL_PROFILING_COMMAND_END,
            sizeof(end_time),
            &end_time,
            NULL
        ),
        "Profiling end"
    );

    cl_uint *results = malloc(buffer_size);

    if (!results) {
        fprintf(stderr, "Result allocation failed\n");
        return EXIT_FAILURE;
    }

    check(
        clEnqueueReadBuffer(
            queue,
            output_buffer,
            CL_TRUE,
            0,
            buffer_size,
            results,
            0,
            NULL,
            NULL
        ),
        "clEnqueueReadBuffer"
    );

    uint64_t checksum = 0;

    for (size_t i = 0; i < WORK_ITEMS; i++) {
        checksum += results[i];
    }

    double duration_ms =
        (double)(end_time - start_time) / 1000000.0;

    double operations =
        (double)WORK_ITEMS * ITERATIONS;

    double score =
        duration_ms > 0.0
        ? operations / (duration_ms / 1000.0)
        : 0.0;

    printf(
        "{"
        "\"benchmark\":\"GPU Integer Compute\","
        "\"category\":\"GPU\","
        "\"backend\":\"OpenCL\","
        "\"device\":\"%s\","
        "\"score\":%.2f,"
        "\"unit\":\"iterations/sec\","
        "\"duration_ms\":%.3f,"
        "\"checksum\":%llu,"
        "\"success\":true"
        "}\n",
        device_name,
        score,
        duration_ms,
        (unsigned long long)checksum
    );

    free(results);

    clReleaseEvent(event);
    clReleaseMemObject(output_buffer);
    clReleaseKernel(kernel);
    clReleaseProgram(program);
    clReleaseCommandQueue(queue);
    clReleaseContext(context);

    return EXIT_SUCCESS;
}