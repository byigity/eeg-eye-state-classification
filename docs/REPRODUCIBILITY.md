# Reproducibility and verification

## Environment and provenance

The original validated computation was performed on MATLAB R2026b Update 4 (26.2.0.3491903), with Signal Processing Toolbox and Statistics and Machine Learning Toolbox. An independent NumPy numerical implementation validated all six experiments. The recorded source output archive was generated 2026-12-28; its SHA-256 is AAAEFCB4D2742D5B09A03253D0F35C949DE48B4288C9BAB107D93FD932DCBA5B. The archive itself is not distributed.

The source in this repository preserves the experimental MATLAB computation; the entry point was adapted to allow the optional Python prediction CSVs to be absent. A separate MATLAB R2026b run of the adapted entry point using the original two locally prepared MAT arrays completed successfully, returned identical aggregate metrics, exported eight figures, and matched all 3,360 native-vs-toolbox decisions. The full pipeline was also tested from scratch: downloaded all 80 official EDFs, assembled both arrays, ran the independent Python implementation using Python 3.12.16, NumPy 2.3.5 and SciPy 1.17.0, then compared all three prediction CSV bodies with the original local reference files. The SHA-256 digests match exactly, verifying all 3,360 decisions across both implementations and source-data acquisition. The original two synthetic data-free tests also passed.

## End-to-end workflow

1. Install Python dependencies with `python -m pip install -r requirements.txt`.
2. Read [data/README.md](../data/README.md). Run `python scripts/prepare_data.py --download` or supply the 80 official local EDFs.
3. Optional but recommended: run `python scripts/generate_reference.py` to recreate all six prediction sequences for cross-language equality checks.
4. Open MATLAB and change to `src/matlab`; run `eeg_sunum`. The program reads only local MAT arrays for model inputs; reference CSVs are checked afterward if all three are present. It writes tables and figures to a unique `EEG_Ciktilar_*` directory and ZIP.
5. Inspect `sonuclar.csv` and `kontrol.txt` for metrics and cross-language reference checks. Inspect `toolbox.txt` for numerical and prediction comparisons; if toolboxes are absent, the independent toolbox tests are skipped or reported as unavailable rather than treated as passes.
6. Compare aggregate counts with [results/metrics.csv](../results/metrics.csv), and window-length results with [results/window-duration.csv](../results/window-duration.csv).
7. For synthetic data-free checks, run `python -m unittest discover -s tests`.

## Signal-processing protocol

- S001–S020: 20 folds; leave one participant's full 28 epochs out each fold. 532 training epochs and 28 test epochs per fold. S021–S040: a fixed model trained on the first 20 subjects, the second cohort uses the scales fitted on the first cohort without refitting.
- Each EDF's first 60 seconds; O1, Oz, O2 in microvolts, 160 Hz. R01 = 0 (eyes open); R02 = 1 (eyes closed).
- Centered symmetric convolution with a 321-tap Hamming-windowed ideal band-pass FIR, passband 2–30 Hz, normalized to unity gain at 10 Hz. Offline processing, not a causal real-time filter.
- Remove 320 samples (2 seconds) from each end; 56 seconds remain; 14 nonoverlapping 640-sample epochs per run. Subtract each epoch's per-channel mean.
- The symmetric Hann window precedes FFT. Scale squared DFT magnitude by sample rate times window energy and double interior positive-frequency bins. Integrate the 0.25-Hz bins over [4,8), [8,13) and [13,30) Hz, dividing by power in [4,30) Hz. The spectral features are nine band ratios: three bands times three channels. Time features are channel-wise RMS and mean absolute successive difference; other feature sets are defined by their explicit columns in `eeg_hesap.m`.
- For 5-NN, fit sample mean and sample standard deviation on training epochs only, replace zero standard deviation with one, use Euclidean distance and equal majority votes. All epochs of a participant stay together for LOSO. The 9-band model was then fitted to S001–S020 and evaluated without updates on S021–S040.
- Confusion matrices use open then closed for both axes; positive class is closed. Accuracy = (TP+TN)/N; sensitivity = TP/(TP+FN); specificity = TN/(TN+FP); binary F1 = 2TP/(2TP+FP+FN).
- The duration sensitivity analysis varies window length and uses the spectral feature group with subject-wise validation. It is exploratory and should not be treated as a fair comparison of real-time latency or evidence of a universally optimal window.

## Numerical checks

Reference CSV integrity (header excluded; LF line endings and a trailing newline, 560 data rows per file):

| Generated local file | SHA-256 of normalized body |
|---|---|
| `kontrol.csv` | `8e32800526e156d355fe11deede4ac3c2006c351a9a04840ba3c9951b31c7585` |
| `alfa3.csv` | `d07e280c38253ccf53b1c34ff33ac68c30a808dd104f9e47acdc5c7243e1783a` |
| `yeni20.csv` | `733a650d3e1832c818fc5dd3fcd69b26887e5b7772c39db04fa1e359f41e64a7` |

The source run's maximal absolute difference for 1,120 epochs × nine relative spectral powers was 4.99600361081e-16. MATLAB manual and toolbox predictions agree exactly across 3,360 comparisons. This measures computational agreement, not perfect biological classification. All results are deterministic for given data and algorithm; small differences caused by tie handling or numeric/library versions should be investigated rather than silently discarded.

## Viewing and auditing a completed run

From `src/matlab`, run `show_figures` and choose the extracted output directory. The optional viewer opens PNG copies, not editable plots. This helper was added after the reference run and has been statically checked only.

From the repository root, run `python scripts/verify.py PATH_TO_EXTRACTED_OUTPUT` after generating the local reference CSVs. The verifier requires the full toolbox outputs. It compares the 3,360 decisions row by row, checks all six pooled metric rows, compares the duration counts and rates, and confirms eight PNG signatures. It also supports a run where optional references were absent at MATLAB runtime, provided that they were independently generated before this check. PNG signatures only check the file type. Review the images visually and read both logs.

See the [technical report](REPORT.md) for the interpretation and the [notice](../NOTICE.md) for attribution and scope.
