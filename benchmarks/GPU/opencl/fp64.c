#define CL_TARGET_OPENCL_VERSION 120

#include <CL/cl.h>

#include <stdio.h>
#include <stdlib.h>

#define WORK_ITEMS 65536
#define ITERATIONS 4096

static void check(cl_int error, const char *operation) {
    if (error != CL_SUCCESS) {
        fprintf(stderr, "%s failed: %d\n", operation, error);
        exit(EXIT_FAILURE);
    }
}

static char *load_file(const char *path) {
    FILE *file = fopen(path, "rb");

    if (!file) {
        perror("Could not open fp64.cl");
        exit(EXIT_FAILURE);
    }

    fseek(file, 0, SEEK_END);
    long size = ftell(file);
    rewind(file);

    if (size < 0) {
        fprintf(stderr, "Could not read kernel size\n");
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

    cl_device_fp_config fp64_config = 0;

    error = clGetDeviceInfo(
        device,
        CL_DEVICE_DOUBLE_FP_CONFIG,
        sizeof(fp64_config),
        &fp64_config,
        NULL
    );

    if (error != CL_SUCCESS || fp64_config == 0) {
        printf(
            "{\"benchmark\":\"GPU FP64 Compute\","
            "\"category\":\"GPU\","
            "\"success\":false,"
            "\"error\":\"FP64 unsupported\"}\n"
        );

        return EXIT_SUCCESS;
    }

    cl_context context = clCreateContext(
        NULL, 1, &device, NULL, NULL, &error
    );
    check(error, "Context");

    cl_command_queue queue = clCreateCommandQueue(
        context,
        device,
        CL_QUEUE_PROFILING_ENABLE,
        &error
    );
    check(error, "Command queue");

    char *source = load_file("fp64.cl");
    const char *sources[] = {source};

    cl_program program = clCreateProgramWithSource(
        context, 1, sources, NULL, &error
    );
    check(error, "Program");

    free(source);

    error = clBuildProgram(
        program, 1, &device, NULL, NULL, NULL
    );

    if (error != CL_SUCCESS) {
        fprintf(stderr, "FP64 kernel compilation failed\n");
        return EXIT_FAILURE;
    }

    cl_kernel kernel = clCreateKernel(
        program, "fp64_compute", &error
    );
    check(error, "Kernel");

    size_t bytes = WORK_ITEMS * sizeof(cl_double);

    cl_mem output = clCreateBuffer(
        context,
        CL_MEM_WRITE_ONLY,
        bytes,
        NULL,
        &error
    );
    check(error, "Output buffer");

    cl_uint iterations = ITERATIONS;

    check(
        clSetKernelArg(kernel, 0, sizeof(output), &output),
        "Output argument"
    );

    check(
        clSetKernelArg(kernel, 1, sizeof(iterations), &iterations),
        "Iteration argument"
    );

    size_t global_size = WORK_ITEMS;
    size_t local_size = 256;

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
        "Kernel execution"
    );

    check(clWaitForEvents(1, &event), "Kernel wait");

    cl_ulong start, end;

    check(
        clGetEventProfilingInfo(
            event,
            CL_PROFILING_COMMAND_START,
            sizeof(start),
            &start,
            NULL
        ),
        "Start profiling"
    );

    check(
        clGetEventProfilingInfo(
            event,
            CL_PROFILING_COMMAND_END,
            sizeof(end),
            &end,
            NULL
        ),
        "End profiling"
    );

    cl_double *results = malloc(bytes);

    if (!results) {
        fprintf(stderr, "Result allocation failed\n");
        return EXIT_FAILURE;
    }

    check(
        clEnqueueReadBuffer(
            queue,
            output,
            CL_TRUE,
            0,
            bytes,
            results,
            0,
            NULL,
            NULL
        ),
        "Read results"
    );

    int valid = 1;

    for (size_t i = 0; i < WORK_ITEMS; i++) {
        if (!(results[i] > 0.0)) {
            valid = 0;
            break;
        }
    }

    double seconds = (double)(end - start) / 1e9;

    double operations =
        (double)WORK_ITEMS * ITERATIONS * 2.0;

    double gflops =
        seconds > 0.0
        ? operations / seconds / 1e9
        : 0.0;

    printf(
        "{"
        "\"benchmark\":\"GPU FP64 Compute\","
        "\"category\":\"GPU\","
        "\"backend\":\"OpenCL\","
        "\"score\":%.3f,"
        "\"unit\":\"GFLOP/s\","
        "\"duration_ms\":%.3f,"
        "\"success\":%s"
        "}\n",
        gflops,
        seconds * 1000.0,
        valid ? "true" : "false"
    );

    free(results);

    clReleaseEvent(event);
    clReleaseMemObject(output);
    clReleaseKernel(kernel);
    clReleaseProgram(program);
    clReleaseCommandQueue(queue);
    clReleaseContext(context);

    return valid ? EXIT_SUCCESS : EXIT_FAILURE;
}