__kernel void repeatability_test(
    __global float *output,
    const uint iterations
) {
    size_t id = get_global_id(0);

    float value = (float)(id + 1) * 0.001f;

    for (uint i = 0; i < iterations; i++) {
        value = value * 1.000001f + 0.000013f;
        value = value * 0.999999f + 0.000017f;
    }

    output[id] = value;
}