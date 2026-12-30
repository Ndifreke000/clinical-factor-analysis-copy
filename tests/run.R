# Rscript tests/run.R
source("R/data.R"); source("R/methods.R")
check <- function(name, ok) if (isTRUE(ok)) cat("ok  ", name, "\n") else stop("FAILED: ", name)

check("a perfect score has an AUC of 1", auc(c(1, 2, 3, 4), c(FALSE, FALSE, TRUE, TRUE)) == 1)
check("equal scores have an AUC of 0.5", auc(rep(1, 4), c(FALSE, TRUE, FALSE, TRUE)) == 0.5)

raw <- data.frame(50, 1, 4, 0, 0, NA, 0, 150, 1, -9, 2, NA, 7, 3)
x <- clean(raw, "Cleveland")
check("zero blood pressure and cholesterol become gaps", is.na(x$blood_pressure) && is.na(x$cholesterol))
check("-9 becomes a gap", is.na(x$st_depression))
check("codes become the right words", x$chest_pain == "no symptoms" && x$thallium_scan == "reversible defect" && x$disease == "yes")

download_data()
d <- load_data()
check("918 patients after removing two copies", nrow(d) == 918)
check("no cholesterol was measured in Switzerland", all(is.na(d$cholesterol[d$hospital == "Switzerland"])))

cols <- c("age", "sex", "cholesterol", "max_heart_rate", "exercise_pain", "st_slope")
train <- d$hospital != "Cleveland"
filled <- complete(fill_mice(d[cols], m = 1, seed = 3, train = train), 1)
check("no gaps are left", !anyNA(filled))
known <- !is.na(d[cols])
check("known values are not changed", all(as.matrix(filled)[known] == as.matrix(d[cols])[known]))

d2 <- data.frame(a = c(1, 2, 3, NA, 1000, 1000), b = factor(c("x", "x", "y", NA, "y", "y")))
s <- fill_simple(d2, c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE))
check("the simple fill learns from training rows only", s$a[4] == 2 && s$b[4] == "x")
