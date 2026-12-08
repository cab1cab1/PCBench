#define CL_TARGET_OPENCL_VERSION 120
#include <CL/cl.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>

#define MAX_ITEMS (1 << 20)
#define ITERATIONS 512
#define TESTS 5

static void check(cl_int err, const char *where) {
    if (err != CL_SUCCESS) {
        fprintf(stderr, "%s failed: %d\n", where, err);
        exit(EXIT_FAILURE);
    }
}

int main(void) {
    const char *source =
        "__kernel void scaling_test(__global float *output, uint iterations) {"
        " size_t id = get_global_id(0);"
        " float value = (float)(id + 1);"
        " for (uint i = 0; i < iterations; i++)"
        " value = value * 1.000001f + 0.000001f;"
        " output[id] = value;"
        "}";

    cl_platform_id platform;
    cl_device_id device;
    cl_uint count;

    check(clGetPlatformIDs(1, &platform, &count), "Platform");
    check(clGetDeviceIDs(platform, CL_DEVICE_TYPE_GPU, 1, &device, NULL),
          "GPU");

    cl_int err;
    cl_context context = clCreateContext(NULL, 1, &device, NULL, NULL, &err);
    check(err, "Context");

    cl_command_queue queue = clCreateCommandQueue(
        context, device, CL_QUEUE_PROFILING_ENABLE, &err
    );
    check(err, "Queue");

    cl_program program = clCreateProgramWithSource(
        context, 1, &source, NULL, &err
    );
    check(err, "Program");

    err = clBuildProgram(program, 1, &device, NULL, NULL, NULL);
    if (err != CL_SUCCESS) {
        size_t log_size = 0;
        clGetProgramBuildInfo(program, device, CL_PROGRAM_BUILD_LOG,
                              0, NULL, &log_size);
        char *log = malloc(log_size + 1);
        if (log) {
            clGetProgramBuildInfo(program, device, CL_PROGRAM_BUILD_LOG,
                                  log_size, log, NULL);
            log[log_size] = '\0';
            fprintf(stderr, "%s\n", log);
            free(log);
        }
        return EXIT_FAILURE;
    }

    cl_kernel kernel = clCreateKernel(program, "scaling_test", &err);
    check(err, "Kernel");

    float *output = malloc(MAX_ITEMS * sizeof(float));
    if (!output) return EXIT_FAILURE;

    cl_mem buffer = clCreateBuffer(
        context, CL_MEM_WRITE_ONLY,
        MAX_ITEMS * sizeof(float), NULL, &err
    );
    check(err, "Buffer");

    printf("{\n  \"benchmark\": \"GPU Workload Scaling\",\n");
    printf("  \"category\": \"GPU\",\n  \"results\": [\n");

    for (int test = 0; test < TESTS; test++) {
        size_t items = (size_t)1 << (10 + test * 2);
        size_t bytes = items * sizeof(float);
        cl_uint iterations = ITERATIONS;

        check(clSetKernelArg(kernel, 0, sizeof(buffer), &buffer), "Arg 0");
        check(clSetKernelArg(kernel, 1, sizeof(iterations), &iterations),
              "Arg 1");

        size_t global_size = items;
        cl_event event;

        check(clEnqueueNDRangeKernel(
            queue, kernel, 1, NULL, &global_size, NULL,
            0, NULL, &event
        ), "Launch");

        check(clWaitForEvents(1, &event), "Wait");

        cl_ulong start, end;
        check(clGetEventProfilingInfo(
            event, CL_PROFILING_COMMAND_START,
            sizeof(start), &start, NULL
        ), "Start time");

        check(clGetEventProfilingInfo(
            event, CL_PROFILING_COMMAND_END,
            sizeof(end), &end, NULL
        ), "End time");

        check(clEnqueueReadBuffer(
            queue, buffer, CL_TRUE, 0, bytes,
            output, 0, NULL, NULL
        ), "Read output");

        double milliseconds = (double)(end - start) / 1.0e6;
        double items_per_second = items / (milliseconds / 1000.0);

        for (size_t i = 0; i < items; i++) {
            if (!isfinite(output[i])) {
                fprintf(stderr, "Invalid result detected.\n");
                return EXIT_FAILURE;
            }
        }

        printf("    {\"work_items\": %zu, \"time_ms\": %.4f, "
               "\"items_per_sec\": %.2f}%s\n",
               items, milliseconds, items_per_second,
               test == TESTS - 1 ? "" : ",");

        clReleaseEvent(event);
    }

    printf("  ]\n}\n");

    clReleaseMemObject(buffer);
    clReleaseKernel(kernel);
    clReleaseProgram(program);
    clReleaseCommandQueue(queue);
    clReleaseContext(context);
    free(output);

    return EXIT_SUCCESS;
}
