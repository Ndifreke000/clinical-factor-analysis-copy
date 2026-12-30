# Clinical Factor Analysis: what matters most when patient data has gaps

Hospital records are full of gaps. This project takes 918 real, anonymous heart patients from four hospitals, fills the gaps, and asks three questions: which factors are linked with heart disease, does a model work at a hospital it has never seen, and was the clever way of filling gaps worth it?

![How much is missing at each hospital](docs/results/gaps.png)

## What I found

| Question | Answer |
|---|---|
| What would I lose by dropping every patient with a gap? | 619 of 918 patients |
| Which factors have a clear link? | 5 of 11: type of chest pain, sex, ST depression, chest pain on exercise and ST slope |
| Does it work at a new hospital? | AUC 0.87 in Cleveland and Budapest, 0.78 in Switzerland, 0.72 in Long Beach. Guessing is 0.50 |
| Was the clever gap filling worth it? | **Not for prediction.** It scored about the same as filling in the middle value |

The [results page](docs/results/README.md) has every number. The code writes it.

## What surprised me

- **The clever method won on only 5 of 11 columns.** MICE guesses each gap from the patient's other values. I hid known values to test it. It did better for heart rate and the exercise tests, and worse for cholesterol and blood pressure. I still use it to test the links, because it repeats the guess 40 times and carries the doubt into the p-values.
- **A cholesterol of 0 means "not measured".** All 123 Swiss patients have it. Left alone, a model would learn that a cholesterol of 0 predicts disease, because 93% of those patients were sick.
- **Patients with no chest symptoms had four times the odds of disease** of those with pain that was not from the heart. That does not mean feeling fine is dangerous. These people had already been sent for a heart test for some reason, so they are not like the general public.

## How it works

1. **Clean.** Impossible zeros become gaps, codes become words, and two repeated rows go.
2. **Leave out** two columns that are over half empty. Filled in, they would be mostly guesses.
3. **Check the filling.** Hide a tenth of the known values, fill them in, compare with the truth, 20 times.
4. **Test the links.** Fill the gaps 40 times with MICE, fit a logistic regression to each copy, combine them, and correct for 11 tests.
5. **Predict.** Train a random forest on three hospitals and test on the fourth. The disease column is never used to fill the gaps here, and the filling learns only from the training hospitals.

## Run it

You need R 4.2 or newer.

```bash
git clone https://github.com/Ndifreke000/clinical-factor-analysis.git
cd clinical-factor-analysis
Rscript -e 'install.packages(c("mice", "ranger", "ggplot2", "jsonlite", "broom", "mitml"))'
Rscript tests/run.R
Rscript run.R
```

The analysis takes about two and a half minutes on a GitHub machine, which runs it on every push. The data (40 KB) downloads by itself and is checked before use.

## Limits

- **This is a study project, not medical advice.** Do not use it to judge anyone's health.
- The patients were seen in the 1980s, and most were men. Results may not hold today or for women.
- A link is not a cause.
- Only 8 of the 123 Swiss patients were healthy, so the Swiss score is very uncertain (0.56 to 0.96).
- The model does not know how common disease is at a new hospital. In Switzerland it expected 62% to be sick, and 93% were.
- MICE assumes a gap can be explained by the other columns. A whole hospital that never measured cholesterol stretches that.

## Data

Janosi, A., Steinbrunn, W., Pfisterer, M. and Detrano, R. (1989). [Heart Disease](https://doi.org/10.24432/C52P4X), UCI Machine Learning Repository, CC BY 4.0. UCI removed the names. The patient files are not copied into this repo.

The code is under the [MIT licence](LICENSE). Made by [Ndifreke Ekanem](https://ndifrekeekanem.github.io).
