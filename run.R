# Run everything: download, clean, fill the gaps, find what matters, test, and write docs/results.
#   Rscript run.R
source("R/data.R"); source("R/methods.R"); source("R/report.R")
suppressPackageStartupMessages(library(parallel))
CORES <- max(1, detectCores())
out <- "docs/results"
dir.create(out, recursive = TRUE, showWarnings = FALSE)

download_data()
d <- load_data()
all_factors <- setdiff(names(d), c("disease", "hospital"))
gaps <- sapply(d[all_factors], function(x) tapply(is.na(x), d$hospital, mean))
missing <- colMeans(is.na(d[all_factors]))
factors <- all_factors[missing <= 0.5]  # a column that is mostly empty would be mostly guesses
cat(nrow(d), "patients. Left out for being over half empty:", setdiff(all_factors, factors), "\n")

cat("Hiding known values to check the filling\n")
checks <- do.call(rbind, mclapply(1:20, function(s) hide_and_check(d[factors], s), mc.cores = CORES))
fill <- aggregate(cbind(simple, mice) ~ column + kind, checks, mean)

cat("Which factors are linked with disease?\n")
imp <- fill_mice(d[c(factors, "hospital", "disease")], m = 40, seed = 1)
formula_of <- function(v) paste("disease ~", paste(v, collapse = " + "))
sets <- complete(imp, "all")
fit_all <- function(v) as.mira(lapply(sets, function(s) glm(as.formula(formula_of(v)), binomial, s)))
full <- fit_all(c(factors, "hospital"))
odds <- summary(pool(full), conf.int = TRUE)
odds <- data.frame(term = as.character(odds$term), odds = exp(odds$estimate), low = exp(odds$conf.low), high = exp(odds$conf.high), p = odds$p.value)
odds <- odds[!grepl("Intercept|^hospital", odds$term), ]
tests <- do.call(rbind, mclapply(factors, function(v) {
  r <- D1(full, fit_all(c(setdiff(factors, v), "hospital")))$result
  data.frame(factor = v, p = unname(r[1, 4]))
}, mc.cores = CORES))
tests$p_adjusted <- p.adjust(tests$p, "holm")  # eleven tests, so luck must be allowed for

cat("Testing on a hospital the model has never seen\n")
runs <- mclapply(levels(d$hospital), function(h) test_on_new_hospital(d, factors, h, seed = 7), mc.cores = CORES)
bad <- Filter(function(r) inherits(r, "try-error"), runs)
if (length(bad)) stop(bad[[1]])
hospitals <- do.call(rbind, lapply(runs, `[[`, "row"))
drops <- sapply(runs, `[[`, "drop")
colnames(drops) <- hospitals$hospital
importance <- data.frame(factor = factors, drop = rowMeans(drops), worst = apply(drops, 1, min), best = apply(drops, 1, max))

write_report(out, list(patients = nrow(d), sick = mean(d$disease == "yes"), no_gaps_all = sum(complete.cases(d[all_factors])),
  no_gaps = sum(complete.cases(d[factors])), missing = missing, gaps = gaps, factors = factors, left_out = setdiff(all_factors, factors),
  fill = fill, odds = odds, tests = tests[order(tests$p), ], hospitals = hospitals, importance = importance[order(-importance$drop), ]))
cat("Wrote", file.path(out, "README.md"), "\n")
