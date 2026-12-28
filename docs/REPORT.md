# Does a four-second EEG window identify eye state in a new person?

## Study and outcome

Each person contributed two one-minute resting recordings. All input features came from O1, Oz and O2. Each window inherited its run label. The dataset contains no per-window check that the eyes remained in the requested state. The [protocol](REPRODUCIBILITY.md) defines the preprocessing and evaluation.

The mean fraction of 4–30 Hz power in the alpha band was **29.42% with eyes open** and **53.53% with eyes closed**, averaging individual channel-window ratios in S001–S020. Those percentages describe spectral composition. Classification performance is computed separately.

![Four input groups under subject-wise cross-validation](../figures/feature-group-accuracy.png)

The spectral model gained 108 correct decisions over the time-domain model. Appending the time-domain features cost 25 correct decisions. Additional dimensions change the Euclidean neighborhood, and the three shares in each channel sum to one. The experiment cannot isolate the cause of the drop.

## Error structure

| Evaluation | Open → open | Open → closed | Closed → open | Closed → closed |
|:--|--:|--:|--:|--:|
| Initial 20, subject-wise validation | 226 | 54 | 78 | 202 |
| Next 20, fixed model | 200 | 80 | 97 | 183 |

![Confusion matrix for the initial cohort, rows are observed conditions](../figures/band-confusion-matrix.png)

Under the initial protocol the classifier detected 202/280 closed windows and rejected 226/280 open windows. Closed precision was 202/256 (78.91%). Always predicting one class yields 50% accuracy on this balanced task. With 28 windows per participant, individual accuracy ranged from 13/28 to 28/28 in the initial group and from 9/28 to 25/28 in the second.

Across individual participants, the sample standard deviations of accuracy were 13.38 and 14.67 percentage points, respectively. These describe dispersion across participants, not uncertainty in the overall mean.

## Duration sensitivity

| Window | Decisions | Correct | Accuracy |
|---:|---:|---:|---:|
| 1 s | 2,240 | 1,563 | 69.78% |
| 2 s | 1,120 | 803 | 71.70% |
| 4 s | 560 | 428 | 76.43% |
| 8 s | 280 | 219 | 78.21% |
| 28 s | 80 | 68 | 85.00% |
| 56 s | 40 | 35 | 87.50% |

A 56-second window yields just one decision per recording. Frequency spacing and the number of training windows also change. Treat the duration sweep as exploratory. The four-second setting remains the primary analysis.

## Interpretation

The second cohort accuracy was 8.04 percentage points lower. The protocol and participant group both changed. Both groups came from the same archive, so this comparison does not measure transfer to a new device or site. Participant-level separation limits identity leakage. It does not remove the fixed recording order, residual ocular or muscular artifacts, or correlation among windows from one person.

Gancio et al. used one-minute, 64-channel data and permutation entropy with a random forest ([Table II](https://doi.org/10.1063/5.0200029)). Furman et al. used about 31 seconds and reported 95.9% with selected time-frequency recurrence features and a linear SVM ([Table 1](https://doi.org/10.1140/epjs/s11734-022-00683-7)). Different durations, representations and splits preclude ranking methods by those numbers.

A future comparison could freeze three separate alpha ratios and nine band ratios, train both on the same subjects and evaluate both on the same previously unused group. A one-decision gap is insufficient evidence of equivalence.

Source: G. Schalk, [EEGMMIDB 1.0.0](https://doi.org/10.13026/C28G6P), via PhysioNet, [ODC-By 1.0](https://opendatacommons.org/licenses/by/1-0/). See [NOTICE](../NOTICE.md). Figures are MATLAB outputs from the study.
