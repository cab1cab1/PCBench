#pragma OPENCL EXTENSION cl_khr_fp64 : enable

__kernel void fp64_compute(
    __global double *output,
    const uint iterations
) {
    size_t id = get_global_id(0);

    double x = (double)(id + 1) * 0.001;

    for (uint i = 0; i < iterations; i++) {
        x = x * 1.000001 + 0.000013;
        x = x * 0.999999 + 0.000017;
    }

    output[id] = x;
}