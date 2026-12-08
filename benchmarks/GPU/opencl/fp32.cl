__kernel void fp32_compute(
    __global float *output,
    const uint iterations
) {
    size_t id = get_global_id(0);

    float x = (float)(id + 1) * 0.001f;

    for (uint i = 0; i < iterations; i++) {
        x = x * 1.000001f + 0.000013f;
        x = x * 0.999999f + 0.000017f;
    }

    output[id] = x;
}