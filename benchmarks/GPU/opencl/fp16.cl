#pragma OPENCL EXTENSION cl_khr_fp16 : enable

__kernel void fp16_compute(
    __global half *output,
    const uint iterations
) {
    size_t id = get_global_id(0);

    half x = convert_half((float)(id + 1) * 0.001f);

    for (uint i = 0; i < iterations; i++) {
        x = x * (half)1.0001f + (half)0.00013f;
        x = x * (half)0.9999f + (half)0.00017f;
    }

    output[id] = x;
}