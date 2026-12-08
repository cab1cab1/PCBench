#define CL_TARGET_OPENCL_VERSION 120

#include <CL/cl.h>

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define ELEMENTS (16 * 1024 * 1024)
#define REPEATS 10

static void check(cl_int error, const char *operation) {
    if (error != CL_SUCCESS) {
        fprintf(stderr, "%s failed: %d\n", operation, error);
        exit(EXIT_FAILURE);
    }
}

static char *load_file(const char *path) {
    FILE *file = fopen(path, "rb");

    if (!file) {
        perror("Could not open memory.cl");
        exit(EXIT_FAILURE);
    }

    fseek(file, 0, SEEK_END);
    long size = ftell(file);
    rewind(file);

    if (size < 0) {
        fprintf(stderr, "Could not determine file size\n");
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
        "clGetPlatformIDs"
    );

    check(
        clGetDeviceIDs(
            platform,
            CL_DEVICE_TYPE_GPU,
            1,
            &device,
            NULL
        ),
        "clGetDeviceIDs"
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

    size_t bytes = ELEMENTS * sizeof(cl_uint);

    cl_uint *input = malloc(bytes);

    if (!input) {
        fprintf(stderr, "Host allocation failed\n");
        return EXIT_FAILURE;
    }

    for (size_t i = 0; i < ELEMENTS; i++) {
        input[i] = (cl_uint)i;
    }

    cl_mem input_buffer = clCreateBuffer(
        context,
        CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR,
        bytes,
        input,
        &error
    );
    check(error, "Input buffer");

    cl_mem output_buffer = clCreateBuffer(
        context,
        CL_MEM_WRITE_ONLY,
        bytes,
        NULL,
        &error
    );
    check(error, "Output buffer");

    char *source = load_file("memory.cl");
    const char *sources[] = {source};

    cl_program program = clCreateProgramWithSource(
        context, 1, sources, NULL, &error
    );
    check(error, "clCreateProgramWithSource");

    free(source);

    error = clBuildProgram(program, 1, &device, NULL, NULL, NULL);

    if (error != CL_SUCCESS) {
        fprintf(stderr, "Kernel compilation failed\n");
        return EXIT_FAILURE;
    }

    cl_kernel kernel = clCreateKernel(
        program, "memory_copy", &error
    );
    check(error, "clCreateKernel");

    check(
        clSetKernelArg(kernel, 0, sizeof(cl_mem), &input_buffer),
        "Input argument"
    );

    check(
        clSetKernelArg(kernel, 1, sizeof(cl_mem), &output_buffer),
        "Output argument"
    );

    size_t global_size = ELEMENTS;
    size_t local_size = 256;

    cl_event event;
    cl_ulong total_ns = 0;

    for (int i = 0; i < REPEATS; i++) {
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

        total_ns += end - start;
        clReleaseEvent(event);
    }

    cl_uint *output = malloc(bytes);

    if (!output) {
        fprintf(stderr, "Output allocation failed\n");
        return EXIT_FAILURE;
    }

    check(
        clEnqueueReadBuffer(
            queue,
            output_buffer,
            CL_TRUE,
            0,
            bytes,
            output,
            0,
            NULL,
            NULL
        ),
        "Read output"
    );

    int valid = 1;

    for (size_t i = 0; i < ELEMENTS; i++) {
        if (output[i] != input[i]) {
            valid = 0;
            break;
        }
    }

    double seconds =
        (double)total_ns / 1e9;

    double transferred_bytes =
        (double)bytes * 2.0 * REPEATS;

    double bandwidth =
        seconds > 0.0
        ? transferred_bytes / seconds / 1e9
        : 0.0;

    printf(
        "{"
        "\"benchmark\":\"GPU Memory Bandwidth\","
        "\"category\":\"GPU\","
        "\"backend\":\"OpenCL\","
        "\"score\":%.3f,"
        "\"unit\":\"GB/s\","
        "\"duration_ms\":%.3f,"
        "\"success\":%s"
        "}\n",
        bandwidth,
        seconds * 1000.0,
        valid ? "true" : "false"
    );

    free(input);
    free(output);

    clReleaseKernel(kernel);
    clReleaseProgram(program);
    clReleaseMemObject(input_buffer);
    clReleaseMemObject(output_buffer);
    clReleaseCommandQueue(queue);
    clReleaseContext(context);

    return valid ? EXIT_SUCCESS : EXIT_FAILURE;
}