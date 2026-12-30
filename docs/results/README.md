# Results

Written by `run.R`. Every number below comes from the run.

**918 patients, 55% of them with heart disease.** Dropping every patient with a gap would leave 299 (462 if the emptiest columns are left out first).

## The gaps

![Missing values by hospital](gaps.png)

Blocked vessels seen on X-ray and Thallium scan are over half empty, so they are left out of everything below.

## Does the filling work?

I hid a tenth of the known values, filled them in both ways and compared with the truth. Average of 20 tries.

| Column | Measure | Simple fill | MICE |
|---|---|---|---|
| Type of chest pain | guessed right, higher is better | 55% | 53% |
| Chest pain on exercise | guessed right, higher is better | 63% | 74% |
| High blood sugar | guessed right, higher is better | 83% | 80% |
| Resting ECG | guessed right, higher is better | 61% | 54% |
| Sex | guessed right, higher is better | 77% | 74% |
| ST slope on exercise | guessed right, higher is better | 56% | 60% |
| Age | error, lower is better | 0.99 | 0.96 |
| Resting blood pressure | error, lower is better | 1.01 | 1.07 |
| Cholesterol | error, lower is better | 0.99 | 1.06 |
| Highest heart rate | error, lower is better | 1.02 | 0.90 |
| ST depression on exercise | error, lower is better | 1.06 | 0.94 |

Errors are in standard deviations, so 1.00 is no better than always guessing the average.

## Which factors are linked with heart disease?

Tested together, with the hospital taken into account, and corrected for 11 tests. 5 show a clear link: type of chest pain, sex, st depression on exercise, chest pain on exercise, st slope on exercise.

| Factor | p-value | Corrected p-value |
|---|---|---|
| Type of chest pain | under 0.001 | under 0.001 |
| Sex | under 0.001 | under 0.001 |
| ST depression on exercise | under 0.001 | under 0.001 |
| Chest pain on exercise | under 0.001 | under 0.001 |
| ST slope on exercise | 0.001 | 0.008 |
| Cholesterol | 0.028 | 0.170 |
| High blood sugar | 0.080 | 0.401 |
| Highest heart rate | 0.186 | 0.745 |
| Age | 0.214 | 0.745 |
| Resting blood pressure | 0.339 | 0.745 |
| Resting ECG | 0.956 | 0.956 |

![Odds ratios](odds.png)

For the measured numbers, the odds change by this much for each unit:

| Factor | Odds ratio | 95% range |
|---|---|---|
| Age | 1.017 | 0.990 to 1.044 |
| Resting blood pressure | 1.006 | 0.994 to 1.018 |
| Cholesterol | 1.004 | 1.000 to 1.008 |
| Highest heart rate | 0.993 | 0.983 to 1.003 |
| ST depression on exercise | 1.838 | 1.453 to 2.325 |

## Does it work at a new hospital?

A random forest learned from three hospitals and was tested on the fourth. AUC: 0.5 is guessing, 1 is perfect.

| Tested on | Patients | Really sick | Predicted sick | AUC (95% range) | With simple fill | Age and sex only |
|---|---|---|---|---|---|---|
| Cleveland | 303 | 46% | 53% | **0.87** (0.82 to 0.90) | 0.86 | 0.71 |
| Budapest | 293 | 36% | 52% | **0.87** (0.83 to 0.91) | 0.86 | 0.68 |
| Switzerland | 123 | 93% | 62% | **0.78** (0.56 to 0.96) | 0.78 | 0.50 |
| Long Beach | 199 | 74% | 72% | **0.72** (0.64 to 0.80) | 0.72 | 0.61 |

![What the model needs most](importance.png)

