#include <ap_int.h>

#define WIDTH 128
#define OUT_W 8   // ceil(log2(WIDTH+1)) for WIDTH=128 -> 8

ap_uint<OUT_W> popcount_hls(ap_uint<WIDTH> x) {

    ap_uint<OUT_W> acc = 0;

    for (int i = 0; i < WIDTH; i++) {
        #pragma HLS UNROLL factor = 64
        acc += x[i];
    }

    return acc;
}
