#define CL_TARGET_OPENCL_VERSION 120

#include <CL/cl.h>

#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#define WORK_ITEMS 65536
#define ITERATIONS 2048
#define WARMUP_RUNS 3
#define MEASURED_RUNS 10

static void check(cl_int error, const char *operation) {
    if (error != CL_SUCCESS) {
        fprintf(stderr, "%s failed: %d\n", operation, error);
        exit(EXIT_FAILURE);
    }
}

static char *load_file(const char *path) {
    FILE *file = fopen(path, "rb");

    if (!file) {
        perror("Could not open repeatability.cl");
        exit(EXIT_FAILURE);
    }

    fseek(file, 0, SEEK_END);
    long size = ftell(file);
    rewind(file);

    if (size < 0) {
        fprintf(stderr, "Invalid kernel size\n");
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

static int compare_double(const void *a, const void *b) {
    double x = *(const double *)a;
    double y = *(const double *)b;

    return (x > y) - (x < y);
}

int main(void) {
    cl_int error;

    cl_platform_id platform;
    cl_device_id device;

    check(clGetPlatformIDs(1, &platform, NULL), "Platform");

    check(
        clGetDeviceIDs(
            platform, CL_DEVICE_TYPE_GPU, 1, &device, NULL
        ),
        "GPU"
    );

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
    check(error, "Queue");

    char *source = load_file("repeatability.cl");
    const char *sources[] = {source};

    cl_program program = clCreateProgramWithSource(
        context, 1, sources, NULL, &error
    );
    check(error, "Program");

    free(source);

    error = clBuildProgram(program, 1, &device, NULL, NULL, NULL);

    if (error != CL_SUCCESS) {
        fprintf(stderr, "Kernel compilation failed\n");
        return EXIT_FAILURE;
    }

    cl_kernel kernel = clCreateKernel(
        program, "repeatability_test", &error
    );
    check(error, "Kernel");

    size_t bytes = WORK_ITEMS * sizeof(cl_float);

    cl_mem output = clCreateBuffer(
        context, CL_MEM_WRITE_ONLY, bytes, NULL, &error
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

    double times[MEASURED_RUNS];

    for (int run = 0; run < WARMUP_RUNS + MEASURED_RUNS; run++) {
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

        if (run >= WARMUP_RUNS) {
            times[run - WARMUP_RUNS] =
                (double)(end - start) / 1e6;
        }

        clReleaseEvent(event);
    }

    cl_float *results = malloc(bytes);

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
        if (!isfinite(results[i])) {
            valid = 0;
            break;
        }
    }

    qsort(
        times,
        MEASURED_RUNS,
        sizeof(double),
        compare_double
    );

    double minimum = times[0];
    double maximum = times[MEASURED_RUNS - 1];

    double total = 0.0;

    for (int i = 0; i < MEASURED_RUNS; i++) {
        total += times[i];
    }

    double mean = total / MEASURED_RUNS;

    double median =
        (times[4] + times[5]) / 2.0;

    double variation =
        mean > 0.0
        ? ((maximum - minimum) / mean) * 100.0
        : 0.0;

    printf(
        "{"
        "\"benchmark\":\"GPU Repeatability\","
        "\"category\":\"GPU\","
        "\"backend\":\"OpenCL\","
        "\"runs\":%d,"
        "\"minimum_ms\":%.4f,"
        "\"maximum_ms\":%.4f,"
        "\"mean_ms\":%.4f,"
        "\"median_ms\":%.4f,"
        "\"range_percent\":%.2f,"
        "\"success\":%s"
        "}\n",
        MEASURED_RUNS,
        minimum,
        maximum,
        mean,
        median,
        variation,
        valid ? "true" : "false"
    );

    free(results);

    clReleaseMemObject(output);
    clReleaseKernel(kernel);
    clReleaseProgram(program);
    clReleaseCommandQueue(queue);
    clReleaseContext(context);

    return valid ? EXIT_SUCCESS : EXIT_FAILURE;
}