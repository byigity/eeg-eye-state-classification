# Dataset provenance and local acquisition

This project uses the [EEG Motor Movement/Imagery Dataset (EEGMMIDB), version 1.0.0](https://physionet.org/content/eegmmidb/1.0.0/), available from PhysioNet. The original dataset contains resting-state and motor tasks. The selected resting runs are R01 (eyes open) and R02 (eyes closed).

## Local acquisition

1. Visit the official dataset page and read its data-use and attribution terms.
2. Download the specified recordings for the relevant participants directly from PhysioNet. Exact participant identifiers and cohort manifests will be included after verification.
3. Keep downloaded EDF recordings and derived local data outside tracked repository files. This directory may contain a local data copy, but Git ignores everything here except this document.
4. Follow the final preprocessing and MATLAB/Python instructions once the validated source is staged.

The project uses 20 participants in its initial comparison and 20 distinct participants for independent evaluation. It uses three occipital channels (O1, Oz, O2) sampled at 160 Hz, and four-second non-overlapping epochs with trimmed recording boundaries.

## Attribution and terms

Schalk, G. (2009). *EEG Motor Movement/Imagery Dataset* (v1.0.0). PhysioNet. [DOI: 10.13026/C28G6P](https://doi.org/10.13026/C28G6P).

The original data are not redistributed through this repository. The dataset's own terms apply; consult the official source for its license, attribution requirements and current access instructions. The dataset license does not establish a license for this project's code or report.
