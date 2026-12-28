# Reproducibility protocol

**Status:** Draft protocol for a private academic research repository. Existing verified comparisons and a Python reproduction are available; the latest MATLAB Toolbox workflow has not yet been run and validated.

## Study question

How well do time-domain and spectral EEG features classify eyes-open versus eyes-closed resting conditions on unseen participants?

## Protocol

1. Acquire the two resting-state recordings (R01 and R02) per participant from PhysioNet EEGMMIDB v1.0.0.
2. Select occipital channels O1, Oz and O2 at the original 160 Hz sampling rate.
3. Construct four-second non-overlapping epochs, after removing recording boundaries. The initial 20-participant experiment contains 560 epochs. Verify precise trimming and epoch counts against final source before release.
4. Extract and compare time-domain statistics, alpha-based features and frequency-band features. Verify precise band definitions, filters, Welch settings and feature order against the final MATLAB implementation.
5. Train a k-nearest-neighbors classifier (k = 5), splitting the initial cohort by participant, not by epoch. For every leave-one-subject-out fold, fit normalization parameters on training participants only and apply them without refitting to the held-out participant.
6. Evaluate on a separate set of 20 participants with no overlap with the initial cohort. Document exact training and model-selection rules for this stage when validating the final scripts.
7. Report accuracy, additional performance metrics with their averaging rules, and confusion matrices. Record the split, feature set and exact metric definition alongside each reported number.

## Reference results to reconcile

| Comparison | Accuracy |
|---|---:|
| Initial-cohort LOSO, nine spectral features | 76.43% |
| Independent 20-participant evaluation, nine spectral features | 68.39% |
| Initial-cohort comparison, three alpha-ratio features | 76.25% |

These are exploratory comparison results, not new MATLAB Toolbox execution results. Treat model/feature selection based on initial LOSO performance as exploratory unless there is a separate nested evaluation or independent holdout supporting the claim.

## Before public release

- Verify MATLAB/toolbox versions, dependencies, run commands and source-tree structure.
- Record participant lists, split manifests and epoch counts, with no raw EEG data committed.
- Re-run final code; preserve experiment configuration and compare outputs with the previous verified results.
- Document necessary data acquisition, preprocessing parameters, normalization and model settings.
- Confirm that features and metric calculations match the report; show variation across participants and explain limitations.
- Review source-code rights, citations, dataset terms, and curated figures; obtain approval before changing repository visibility.

No raw EEG files or personal documents are required in Git. The final public reproduction instructions will be completed after the validated workflow and report are ready.
