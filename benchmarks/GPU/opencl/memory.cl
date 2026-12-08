__kernel void memory_copy(
    __global const uint *input,
    __global uint *output
) {
    size_t id = get_global_id(0);

    output[id] = input[id];
}w