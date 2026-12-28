# Local data preparation

Obtain EEGMMIDB v1.0.0 from [PhysioNet](https://physionet.org/content/eegmmidb/1.0.0/), under the [Open Data Commons Attribution License v1.0](https://opendatacommons.org/licenses/by/1-0/). The original dataset was contributed by Gerwin Schalk and colleagues, BCI R&D Program, Wadsworth Center. No data are bundled or redistributed by this repository.

The study uses S001–S040, runs R01 (eyes open) and R02 (eyes closed), 80 EDF files total. The direct file path is `https://physionet.org/files/eegmmidb/1.0.0/S001/S001R01.edf` for the first record, with subject and run replaced accordingly.

```bash
python -m pip install -r requirements.txt
python scripts/prepare_data.py --download
```

Or put existing EDFs in `data/raw/S001/S001R01.edf` etc. (flat filenames under `data/raw/` also work) and run `python scripts/prepare_data.py`. Optional `--edf-dir` and `--out` parameters specify local paths.

The script parses EDF+ and uses the recorded physical calibration to retain microvolt units. It extracts O1, Oz, O2, at 160 Hz, for the first 60 seconds and writes two ignored local files under `src/matlab/veri/`, each with `eeg` of size 9600 × 3 × 40 and scalar `fs=160`:
- `EEG.mat`: S001–S020, alternating R01/R02 for each subject.
- `test.mat`: S021–S040, alternating R01/R02.

The optional independent Python script produces three local CSVs of predictions only for verification; none are model inputs.

## Required attribution

Schalk, G. (2009). *EEG Motor Movement/Imagery Dataset* (v1.0.0). PhysioNet. RRID:SCR_007345. [10.13026/C28G6P](https://doi.org/10.13026/C28G6P).

Schalk et al. (2004). BCI2000: A General-Purpose Brain-Computer Interface (BCI) System. *IEEE Transactions on Biomedical Engineering*, 51(6), 1034–1043. [10.1109/TBME.2004.827072](https://doi.org/10.1109/TBME.2004.827072).

Pollard et al. (2026). PhysioNet as a global platform for biomedical research. *Nature Health*. [10.1038/s44360-026-00096-z](https://doi.org/10.1038/s44360-026-00096-z).

The dataset license applies to original and adapted database materials independently of any source-code license. Follow the provider's terms; keep raw recordings and generated data local. No clinical or identification use is intended.
