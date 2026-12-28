# EEG Eye-State Classification

**Research in progress** · MATLAB · EEG signal processing · Machine learning

## Abstract

Can resting-state electroencephalography (EEG) distinguish eyes-open from eyes-closed conditions in participants absent from model training? This project compares time- and frequency-domain EEG features under participant-independent evaluation. The physiological motivation is alpha blocking: occipital alpha activity typically weakens when the eyes open, although its magnitude differs across individuals.

## Experimental design

| Component | Specification |
|---|---|
| Dataset | PhysioNet EEG Motor Movement/Imagery Database |
| Conditions | Resting eyes open (R01) and eyes closed (R02) |
| Initial cohort | 20 participants |
| Independent cohort | 20 additional participants |
| Channels | O1, Oz, O2 (occipital) |
| Sampling rate | 160 Hz |
| Epochs | 4 seconds, non-overlapping, with recording boundary trimming |
| Initial samples | 560 labeled epochs |
| Classifier | k-nearest neighbors (k = 5) |
| Validation | Leave-one-subject-out (LOSO), with training-only normalization; independent subject holdout |

## Preliminary results

These values are from existing verified research comparisons and a Python reproduction. They are not claims for the latest MATLAB Toolbox implementation, whose final execution is pending.

| Feature / evaluation | Accuracy |
|---|---:|
| Nine spectral features · initial cohort LOSO | 76.43% |
| Nine spectral features · independent cohort evaluation | 68.39% |
| Three alpha-ratio features · initial cohort comparison | 76.25% |

The independent cohort result indicates the difficulty of generalizing to previously unseen participants. Randomly partitioning epochs from the same participant across training and testing can overstate performance, so those results would not be directly comparable.

## Limitations

- The analysis focuses on a limited set of occipital channels and participants.
- Alpha blocking varies across individuals; artifacts and recording-condition order may confound EEG features.
- Multiple exploratory feature comparisons need independent evaluation when used for model selection.
- Final MATLAB execution and consolidated technical report remain pending.
- This is an academic research project, not a clinical or diagnostic system.

## Repository and reproducibility

- [Data provenance and acquisition](data/README.md)
- [Reproducibility protocol](docs/REPRODUCIBILITY.md)
- Source and curated figures will be staged after review; raw EEG recordings, local experiment output and private academic documents are excluded.

## Release plan

1. Complete and validate the MATLAB Toolbox workflow.
2. Verify exact participant IDs, preprocessing, features, normalization and evaluation against the generated outputs.
3. Curate MATLAB/Python source, environment requirements, reproducible figures and a technical report documenting methods, results and limitations.
4. Review attribution, data handling and source licensing before approving a public release.

## Data citation

Schalk, G. (2009). *EEG Motor Movement/Imagery Dataset* (v1.0.0). PhysioNet. [https://doi.org/10.13026/C28G6P](https://doi.org/10.13026/C28G6P).

[Dataset source and terms](https://physionet.org/content/eegmmidb/1.0.0/).

Repository visibility is private while the release is being prepared.
