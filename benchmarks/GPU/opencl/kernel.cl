__kernel void integer_compute(
    __global uint *output,
    const uint iterations
) {
    size_t id = get_global_id(0);

    uint value = (uint)id + 1;

    for (uint i = 0; i < iterations; i++) {
        value = value * 1664525u + 1013904223u;
        value ^= value >> 16;
    }

    output[id] = value;
}