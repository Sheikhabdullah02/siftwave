/* The filter from siftwave.m in plain C, one sample at a time, as a signal processor would run it.
   Build and check: gcc -O2 -Wall fir.c -o fir -lm && ./fir */
#include <math.h>
#include <stdio.h>
#include "filter_data.h"

static double history[TAPS];
static int newest = 0;

/* The circular buffer overwrites the oldest sample, so nothing has to be shifted. */
static double fir(double sample)
{
    double sum = 0.0;
    int at = newest;
    history[newest] = sample;
    for (int i = 0; i < TAPS; i++) {
        sum += taps[i] * history[at];
        at = at == 0 ? TAPS - 1 : at - 1;
    }
    newest = (newest + 1) % TAPS;
    return sum;
}

int main(void)
{
    double worst = 0.0;
    for (int n = 0; n < SAMPLES; n++) {
        double error = fabs(fir(input[n]) - expected[n]);
        if (error > worst) worst = error;
    }
    printf("%d samples, largest difference from MATLAB/Octave: %.2e V\n", SAMPLES, worst);
    return worst < 1e-6 ? 0 : 1;
}
