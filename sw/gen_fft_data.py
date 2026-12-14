import numpy as np

N = 16  # Start with 16; scale to 64 once verified
LOG2_N = int(np.log2(N))
Q15_MAX = 32767

# 1. Bit-reversal table
bitrev = [int(f"{i:0{LOG2_N}b}"[::-1], 2) for i in range(N)]

# 2. Twiddle LUTs: W_N^k = cos(2*pi*k/N) - j*sin(2*pi*k/N)
k = np.arange(N // 2)
tw_re = np.round(Q15_MAX * np.cos(2 * np.pi * k / N)).astype(np.int32)
tw_im = np.round(-Q15_MAX * np.sin(2 * np.pi * k / N)).astype(np.int32)

# 3. Test input: two tones at bin 2 and bin 5 (amplitude 0.4 each to prevent overflow)
n = np.arange(N)
sig = 0.6 * np.cos(2 * np.pi * 1 * n / N) + 0.2 * np.cos(2 * np.pi * 7 * n / N)
in_re = np.round(Q15_MAX * sig).astype(np.int32)
in_im = np.zeros(N, dtype=np.int32)

# 4. Bit-exact Python reference matching C integer math
def q15_fft_ref(re, im):
    re, im = list(map(int, re)), list(map(int, im))
    for i in range(N):
        j = bitrev[i]
        if i < j:
            re[i], re[j] = re[j], re[i]
            im[i], im[j] = im[j], im[i]

    length, step = 2, N >> 1
    while length <= N:
        half = length >> 1
        for i in range(0, N, length):
            tw_idx = 0
            for j in range(half):
                u, v = i + j, i + j + half
                wr, wi = int(tw_re[tw_idx]), int(tw_im[tw_idx])
                tw_idx += step

                br, bi = re[v], im[v]
                tr = (br * wr + bi * (-wi) + 16384) >> 15
                ti = (br * wi + bi * wr + 16384) >> 15

                ar, ai = re[u], im[u]
                re[u] = (ar + tr) >> 1
                im[u] = (ai + ti) >> 1
                re[v] = (ar - tr) >> 1
                im[v] = (ai - ti) >> 1
        length <<= 1
        step >>= 1
    return re, im

exp_re, exp_im = q15_fft_ref(in_re, in_im)

# Compare against floating-point NumPy FFT (scaled by 1/N due to >>1 per stage)
np_fft = np.fft.fft(in_re / Q15_MAX) / N
q15_complex = (np.array(exp_re) + 1j * np.array(exp_im)) / Q15_MAX
sqnr = 10 * np.log10(np.sum(np.abs(np_fft)**2) / np.sum(np.abs(np_fft - q15_complex)**2))

def fmt_arr(name, arr):
    vals = ", ".join(str(int(x)) for x in arr)
    return f"int32_t {name}[{len(arr)}] = {{ {vals} }};\n"

with open("fft_data.h", "w") as f:
    f.write(f"#ifndef FFT_DATA_H\n#define FFT_DATA_H\n#include <stdint.h>\n\n")
    f.write(f"#define FFT_N {N}\n\n")
    f.write(fmt_arr("bitrev_lut", bitrev))
    f.write(fmt_arr("tw_re", tw_re))
    f.write(fmt_arr("tw_im", tw_im))
    f.write(fmt_arr("fft_re", in_re))
    f.write(fmt_arr("fft_im", in_im))
    f.write("#endif\n")

print(f"Generated fft_data.h (N={N}) | Reference SQNR vs NumPy: {sqnr:.2f} dB")
for idx in range(N):
    print(f"Bin {idx:2d}: exp=({exp_re[idx]:6d}, {exp_im[idx]:6d}) | "
          f"numpy=({np_fft[idx].real*Q15_MAX:7.1f}, {np_fft[idx].imag*Q15_MAX:7.1f})")