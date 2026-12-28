# EEG Eye-State Classification

**Participant-independent EEG signal processing and machine learning in MATLAB**

[Technical report](docs/REPORT.md) · [Reproduction instructions](docs/REPRODUCIBILITY.md) · [Data attribution and use](NOTICE.md)

## Abstract

This educational project asks whether resting-state EEG can distinguish eyes-open from eyes-closed conditions in participants unseen during training. Occipital alpha suppression (alpha blocking) is the physiological motivation. Five feature representations are compared using a 5-nearest-neighbor classifier and subject-wise validation. Nine relative spectral features attained **76.43%** accuracy on leave-one-subject-out (LOSO) evaluation of the first 20 subjects, compared with **68.39%** on a disjoint 20-subject evaluation. Three channel-wise alpha ratios reached 76.25% in the initial cohort. The six extra ratios corrected 35 errors and introduced 34 others. The net gain was one correct decision across 560 windows.

![MATLAB spectrum of eyes-open and eyes-closed EEG, with the alpha band shaded](figures/mean-spectrum.png)

*Mean power spectral density from the initial 20 participants. Blue shows open eyes and orange shows closed eyes. The two curves separate most near 10 Hz. Figures use the Turkish labels from the course project.*

## Experiment overview

| Item | Specification |
|---|---|
| Data | PhysioNet EEGMMIDB v1.0.0; resting baseline R01 (open) and R02 (closed) |
| Cohorts | S001–S020: LOSO and final training; S021–S040: disjoint fixed-model test |
| Channels / sampling | O1, Oz, O2 / 160 Hz; 60 seconds per condition |
| Preprocessing | 320th-order centered Hamming-window FIR, 2–30 Hz; gain normalized at 10 Hz; 2 seconds removed from each recording end |
| Features | 4-second nonoverlapping mean-centered epochs; RMS, mean absolute successive difference, relative theta/alpha/beta power |
| Spectral estimator | Symmetric Hann window, one-sided periodogram; 0.25 Hz frequency bins; theta 4–<8 Hz, alpha 8–<13 Hz, beta 13–<30 Hz, normalized by 4–<30 Hz power |
| Classification | Euclidean 5-NN, equal votes, training-only sample-standard-deviation z-score |
| Validation | 20-subject LOSO; separate 20-subject fixed model without refitting on test |
| Epochs | 560 in each cohort, balanced between open and closed |

## Results

Eyes closed is the positive class. All six rows below represent 560 predictions.

| Features / evaluation | Correct | Accuracy | Sensitivity | Specificity | F1 |
|---|---:|---:|---:|---:|---:|
| Mean alpha ratio (1), LOSO | 412 | 73.57% | 73.57% | 73.57% | 73.57% |
| Time domain (6), LOSO | 320 | 57.14% | 56.07% | 58.21% | 56.68% |
| Relative band powers (9), LOSO | 428 | **76.43%** | 72.14% | 80.71% | 75.37% |
| Combined (15), LOSO | 403 | 71.96% | 64.29% | 79.64% | 69.63% |
| Channel-wise alpha (3), LOSO | 427 | 76.25% | 73.93% | 78.57% | 75.69% |
| Relative band powers (9), held-out S021–S040 | 383 | **68.39%** | 65.36% | 71.43% | 67.40% |

![Four-feature-group accuracy from MATLAB](figures/feature-group-accuracy.png)

![Nine-band LOSO confusion matrix from MATLAB](figures/band-confusion-matrix.png)

Mean relative alpha power was 29.42% with eyes open and 53.53% with eyes closed in the initial cohort. The nine-band representation obtained only one more correct prediction than the three-alpha representation (428 vs. 427); it is not evidence of a statistically reliable advantage. With the nine-band features, the LOSO confusion matrix is `[[226,54],[78,202]]`, and the independent cohort matrix is `[[200,80],[97,183]]` (rows true, columns predicted; open then closed).

The original MATLAB R2026b run and independent Python predictions matched on all 3,360 decisions from the six experiments. Signal Processing Toolbox reproduced relative band powers within 4.996 × 10⁻¹⁶ maximum absolute difference; Statistics and Machine Learning Toolbox yielded an identical set of predictions. The data-free repository adaptation was rerun on the two locally prepared data arrays, without reference CSV files, reproducing all counts and eight plots. A fresh end-to-end download of all 80 EDF files, assembly and independent Python evaluation reproduced every reference prediction (all three 560-row CSV bodies matched SHA-256 digests).

## Reproduce

Install MATLAB R2026b (Signal Processing Toolbox and Statistics and Machine Learning Toolbox recommended for cross-checks), Python 3.12 (tested on 3.12.16) and the pinned Python dependencies. Get only the selected official EDF recordings, not a committed data archive.

```bash
python -m pip install -r requirements.txt
python scripts/prepare_data.py --download
python scripts/generate_reference.py
```

Downloading 80 individual recordings requires access to PhysioNet. If using existing EDFs, follow the [data instructions](data/README.md) and omit `--download`. Independent Python reference generation is optional but required to compare per-epoch predictions across languages.

Then, from the repository root in MATLAB:

```matlab
cd('src/matlab')
eeg_sunum
```

This recreates data-derived tables and eight 300-DPI figures in a new timestamped output directory. The exporter saves figures in the background. In MATLAB, run `show_figures` and choose the output folder to open the saved PNG files without running the experiment again. It does not commit the underlying recordings, intermediate data or per-epoch predictions. See [the full reproducibility protocol](docs/REPRODUCIBILITY.md).

For a full check, generate the Python references, enable both MATLAB toolboxes and run the following from the repository root. Replace the example path with the extracted output directory.

```bash
python -m unittest discover -s tests -v
python scripts/verify.py src/matlab/EEG_Ciktilar_YYYYMMDD_HHMMSS_mmm
```

## Repository layout

- `src/matlab/` — source for signal processing, classification, visualization and toolbox verification
- `scripts/` — acquisition/assembly and independent reference generation
- `tests/` — synthetic, data-free checks
- `data/README.md` — download instructions, provenance and license information
- `results/` — aggregate verified metrics only
- `figures/` — selected aggregate plots from MATLAB
- `docs/` — methodology and reproducibility

## Limitations

The cohorts are small and consecutive selections, only occipital channels are used, and the dataset is controlled resting EEG, not real-time mobile recordings. The class conditions are not randomized in the source baseline run order. Artifacts, individual differences and session effects may affect accuracy. The LOSO results support exploratory comparisons; they do not establish independently tuned feature superiority. The holdout result is a fixed-model estimate from the same source database, not external-site validation. Results from longer windows are not directly comparable because the number of windows and time resolution change.

## Data attribution and intended use

This is a student educational research project, **for educational and research purposes only**, not a medical device or clinical diagnostic system. No raw EEG, personal student documents, third-party articles or MATLAB proprietary code are distributed. Dataset terms are separate from project-source rights; no project software license has been selected.

- Schalk, G. (2009). *EEG Motor Movement/Imagery Dataset* (v1.0.0). PhysioNet, RRID:SCR_007345. [DOI](https://doi.org/10.13026/C28G6P).
- Schalk et al. (2004). BCI2000: A general-purpose brain-computer interface system. *IEEE Transactions on Biomedical Engineering*, 51(6), 1034–1043. [DOI](https://doi.org/10.1109/TBME.2004.827072).
- Pollard et al. (2026). PhysioNet as a global platform for biomedical research. *Nature Health*. [DOI](https://doi.org/10.1038/s44360-026-00096-z).
- Hartoyo et al. (2020). Inferring a simple mechanism for alpha-blocking by fitting a neural population model to EEG spectra. *PLOS Computational Biology*. [DOI](https://doi.org/10.1371/journal.pcbi.1007662).
- Mattiev et al. (2023). Assessment of model accuracy in eyes open and closed EEG data: Effect of data pre-processing and validation methods. *Bioengineering*, 10(1), 42. [DOI](https://doi.org/10.3390/bioengineering10010042).

The plots and analysis derive from EEGMMIDB v1.0.0 by Gerwin Schalk and colleagues, via PhysioNet under [ODC-By 1.0](https://opendatacommons.org/licenses/by/1-0/). Read [the original source](https://physionet.org/content/eegmmidb/1.0.0/) and [project notices](NOTICE.md).
