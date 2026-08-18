#include <ap_int.h>

#define WIDTH 128
#define OUT_W 8   // ceil(log2(WIDTH+1)) for WIDTH=128 -> 8

ap_uint<OUT_W> lzc_hls_naive(ap_uint<WIDTH> x) {

    if (x == 0) return ap_uint<OUT_W>(WIDTH);

    ap_uint<OUT_W> cnt = 0;

    for (int i = WIDTH - 1; i >= 0; i--) {
        #pragma HLS UNROLL factor = 64
        if (x[i] == 0) {
            cnt++;
        } else {
            break;
        }
    }

    return cnt;
}
