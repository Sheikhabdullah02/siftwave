1;
% Siftwave: design low-pass filters, clean a noisy signal, and export the filter to C.
% Runs in MATLAB or GNU Octave, no toolboxes.

function h = lowpass(order, cutoff, fs, shape)
  m = (0:order) - order/2;
  h = 2*cutoff/fs * ones(size(m));
  k = m ~= 0;
  h(k) = sin(2*pi*cutoff/fs*m(k)) ./ (pi*m(k));
  if strcmp(shape, 'hamming')
    h = h .* (0.54 - 0.46*cos(2*pi*(0:order)/order));
  end
  h = h / sum(h);                                   % exactly 1 at zero frequency
end

function db = response(h, f, fs)
  db = 20*log10(abs(exp(-2j*pi*f(:)*(0:numel(h)-1)/fs) * h(:)) + 1e-12);
end

% 1. The same job with two window shapes: pass up to 3000 Hz, stop from 3350 Hz.
fs = 31350;  pass = 3000;  stop = 3350;  order = 360;
f = linspace(0, fs/2, 6000)';
fig = figure('visible', 'off', 'position', [0 0 900 430]); hold on;
shapes = {'rectangular', 'hamming'};  colours = [0.85 0.41 0.17; 0.05 0.45 0.56];
for k = 1:2
  db = response(lowpass(order, (pass + stop)/2, fs, shapes{k}), f, fs);
  fprintf('%-12s ripple in the pass band %.2f dB, weakest blocking %.1f dB\n', shapes{k}, max(db(f <= pass)) - min(db(f <= pass)), -max(db(f >= stop)));
  plot(f, db, 'color', colours(k,:), 'linewidth', 1.4);
end
fprintf('delay %.2f ms\n', 1000*order/2/fs);
grid on; xlim([2000 5000]); ylim([-90 5]); xlabel('Frequency (Hz)'); ylabel('Gain (dB)'); legend('No window', 'Hamming window');
print(fig, 'response.png', '-dpng', '-r130');

% 2. Keep a slow 8 Hz wave (50 rad/s) and remove three faster ones.
fs = 1e6;  t = (0:499999)'/fs;
wanted = 12*sin(50*t);
noise = 5*sin(20000*t) + 8*sin(100000*t) + 2.7*sin(1500000*t);
fig = figure('visible', 'off', 'position', [0 0 900 430]); hold on;
quality = @(clean, got) 10*log10(sum(clean.^2)/sum((got - clean).^2));
fprintf('before: %.1f dB\n', quality(wanted, wanted + noise));
orders = [100 2000];
for k = 1:2
  h = lowpass(orders(k), 500, fs, 'hamming');
  y = filter(h, 1, wanted + noise);
  use = orders(k)+1:numel(t);                       % skip the start, where the filter is still filling
  fprintf('order %4d: %.1f dB, 3183 Hz wave cut by %.1f dB\n', orders(k), quality(wanted(use - orders(k)/2), y(use)), -response(h, 20000/2/pi, fs));
  result{k} = y;
end
show = 100001:104000;
plot(1000*t(show), wanted(show) + noise(show), 'color', [0.8 0.84 0.88]);
plot(1000*t(show), result{1}(show), 'color', colours(1,:), 'linewidth', 1.2);
plot(1000*t(show), result{2}(show), 'color', colours(2,:), 'linewidth', 2);
xlabel('Time (ms)'); ylabel('Volts'); legend('Input', 'Order 100', 'Order 2000'); xlim(1000*t(show([1 end])));
print(fig, 'cleaned.png', '-dpng', '-r130');

% 3. Export the good filter, a test input and the expected output for the C version.
h = lowpass(2000, 500, fs, 'hamming');  count = 6000;
x = wanted(1:count) + noise(1:count);  y = filter(h, 1, x);
out = fopen('filter_data.h', 'w');
fprintf(out, '/* Written by siftwave.m. Do not edit. */\n#define TAPS %d\n#define SAMPLES %d\n', numel(h), count);
arrays = {'taps', h; 'input', x; 'expected', y};
for k = 1:3
  fprintf(out, 'static const double %s[] = {\n', arrays{k,1});
  fprintf(out, '%.10g, %.10g, %.10g, %.10g, %.10g, %.10g,\n', arrays{k,2});
  fprintf(out, '};\n');
end
fclose(out);
