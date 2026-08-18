#include <ap_int.h>

static const ap_int<16> h[7] = {
    (ap_int<16>)1, (ap_int<16>)2, (ap_int<16>)3, (ap_int<16>)4, (ap_int<16>)3, (ap_int<16>)2, (ap_int<16>)1
};

ap_int<40> fir_hls_naive(ap_int<16> x_in) {

    static ap_int<16> x_d[7];

    for (int i = 6; i > 0; i--) {
        #pragma HLS UNROLL
        x_d[i] = x_d[i-1];
    }
    x_d[0] = x_in;

    ap_int<40> acc = 0;
    for (int i = 0; i < 7; i++) {
        #pragma HLS UNROLL factor = 2
        acc += (ap_int<40>)x_d[i] * (ap_int<40>)h[i];
    }

    return acc;
}
