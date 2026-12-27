# Siftwave: FIR filter design in MATLAB and C

Designs digital filters in MATLAB, cleans a noisy signal with one, then runs the same filter in plain C.

![A noisy signal, a weak filter and a strong one](cleaned.png)

## What it found

- **A filter can look right and still do little.** The first design had 101 taps. It barely touched the closest unwanted wave, cutting it by 0.7 dB. With 2,001 taps the cut is 79 dB, and the clean signal went from 1.8 dB above the noise to 77 dB.
- **How you cut the filter off matters.** At the same length, a Hamming window took the ripple from 0.69 dB to 0.03 dB and doubled the blocking, from 26 to 55 dB. The cost is a slightly wider edge.
- **The C version matches.** Over 6,000 samples, the largest difference from the MATLAB result was under a billionth of a volt.

![Two filters of the same length, with and without a window](response.png)

## Run it

Open `siftwave.m` in MATLAB and press Run, or:

```bash
octave siftwave.m
```

This also writes `filter_data.h`, which the C version uses:

```bash
gcc -O2 -Wall fir.c -o fir -lm && ./fir
```

## Limits

- The input is made of four known waves, not a recording.
- The C code ran on a normal computer, not on a signal processor. There, 2,001 taps for a million samples a second would be too much work; lowering the sample rate first is the usual answer.
