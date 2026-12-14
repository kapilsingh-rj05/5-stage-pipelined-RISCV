#include <stdint.h>
#include "mac_ops.h"
#include "fft_data.h"

#define USE_CUSTOM_MAC 1  // Set to 0 first to verify baseline RV32IM

// Watch this word in Verilator to halt simulation and dump fft_re/fft_im
volatile uint32_t fft_done_flag = 0;

int main(void) {
    // 1. Bit-reversal permutation
    for (int i = 0; i < FFT_N; i++) {
        int j = bitrev_lut[i];
        if (i < j) {
            int32_t tmp;
            tmp = fft_re[i]; fft_re[i] = fft_re[j]; fft_re[j] = tmp;
            tmp = fft_im[i]; fft_im[i] = fft_im[j]; fft_im[j] = tmp;
        }
    }

    // 2. Iterative Cooley-Tukey DIT stages (no hardware division)
    for (int len = 2, step = FFT_N >> 1; len <= FFT_N; len <<= 1, step >>= 1) {
        int half = len >> 1;
        for (int i = 0; i < FFT_N; i += len) {
            int tw_idx = 0;
            for (int j = 0; j < half; j++) {
                int u = i + j;
                int v = u + half;

                int32_t wr = tw_re[tw_idx];
                int32_t wi = tw_im[tw_idx];
                tw_idx += step;

                int32_t br = fft_re[v];
                int32_t bi = fft_im[v];
                int32_t tr, ti;

#if USE_CUSTOM_MAC
                // T_r = br*wr + bi*(-wi)
                rv_clracc();
                rv_mac(br, wr);
                rv_mac(bi, -wi);
                tr = (rv_mvacc() + 16384) >> 15;

                // T_i = br*wi + bi*wr
                rv_clracc();
                rv_mac(br, wi);
                rv_mac(bi, wr);
                ti = (rv_mvacc() + 16384) >> 15;
#else
                tr = (br * wr - bi * wi + 16384) >> 15;
                ti = (br * wi + bi * wr + 16384) >> 15;
#endif

                int32_t ar = fft_re[u];
                int32_t ai = fft_im[u];

                fft_re[u] = (ar + tr) >> 1;
                fft_im[u] = (ai + ti) >> 1;
                fft_re[v] = (ar - tr) >> 1;
                fft_im[v] = (ai - ti) >> 1;
            }
        }
    }

    fft_done_flag = 0xCAFEBABE;
    return 0;
}