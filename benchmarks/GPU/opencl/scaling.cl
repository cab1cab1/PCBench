__kernel void scaling_test(
    __global float *output,
    const uint iterations
) {
    size_t id = get_global_id(0);

    float value = (float)(id + 1);

    for (uint i = 0; i < iterations; i++) {
        value = value * 1.000001f + 0.000001f;
    }

    output[id] = value;
}