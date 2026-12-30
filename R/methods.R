suppressPackageStartupMessages({library(mice); library(ranger)})

# Chance that a sick patient gets a higher score than a healthy one. 0.5 is guessing, 1 is perfect.
auc <- function(score, sick) {
  r <- rank(score)
  n1 <- sum(sick)
  n0 <- sum(!sick)
  (sum(r[sick]) - n1 * (n1 + 1) / 2) / (n1 * n0)
}

most_common <- function(x) factor(names(which.max(table(x))), levels = levels(x))

# The simple way: the middle value, or the most common answer. Learned from the training rows only.
fill_simple <- function(d, train = rep(TRUE, nrow(d))) {
  for (v in names(d)) {
    gap <- is.na(d[[v]])
    if (any(gap)) d[[v]][gap] <- if (is.factor(d[[v]])) most_common(d[[v]][train]) else median(d[[v]][train], na.rm = TRUE)
  }
  d
}

# MICE: guess each column from the others, again and again, and do the whole thing m times.
# Rows with train = FALSE get their gaps filled, but the guessing models never learn from them.
fill_mice <- function(d, m, seed, train = rep(TRUE, nrow(d))) {
  mice(d, m = m, maxit = 10, seed = seed, ignore = !train, printFlag = FALSE)
}

# Hide a tenth of the known values in each column, fill them in, and see how close each way gets.
hide_and_check <- function(d, seed) {
  set.seed(seed)
  hidden <- lapply(d, function(x) sample(which(!is.na(x)), floor(0.1 * sum(!is.na(x)))))
  holes <- d
  for (v in names(d)) holes[[v]][hidden[[v]]] <- NA
  simple <- fill_simple(holes)
  sets <- complete(fill_mice(holes, m = 5, seed = seed), "all")
  do.call(rbind, lapply(names(d), function(v) {
    at <- hidden[[v]]
    truth <- d[[v]][at]
    if (is.factor(truth)) {
      votes <- sapply(sets, function(s) as.character(s[[v]][at]))
      guess <- apply(votes, 1, function(x) names(which.max(table(x))))
      data.frame(column = v, kind = "share right", simple = mean(simple[[v]][at] == truth), mice = mean(guess == truth))
    } else {
      guess <- rowMeans(sapply(sets, function(s) s[[v]][at]))
      off <- function(g) sqrt(mean((g - truth)^2)) / sd(d[[v]], na.rm = TRUE)
      data.frame(column = v, kind = "typical error", simple = off(simple[[v]][at]), mice = off(guess))
    }
  }))
}

forest <- function(x, sick, seed) {
  ranger(x = x, y = factor(sick, levels = c(FALSE, TRUE)), probability = TRUE, num.trees = 500, min.node.size = 10, seed = seed, num.threads = 2)
}
score <- function(model, x) predict(model, x, num.threads = 2)$predictions[, "TRUE"]

# Learn from three hospitals and test on the fourth, which the model has never seen.
# The answer (disease) is left out of the gap filling, or it would leak into the filled values.
test_on_new_hospital <- function(d, factors, hospital, seed) {
  sick <- d$disease == "yes"
  train <- d$hospital != hospital
  x <- d[factors]
  sets <- complete(fill_mice(x, m = 5, seed = seed, train = train), "all")
  models <- lapply(sets, function(s) forest(s[train, ], sick[train], seed))
  predict_all <- function(change = identity) {
    rowMeans(mapply(function(model, s) score(model, change(s[!train, ])), models, sets))
  }
  p <- predict_all()
  simple <- fill_simple(x, train)
  p_simple <- score(forest(simple[train, ], sick[train], seed), simple[!train, ])
  basic <- data.frame(sick = sick, age = d$age, sex = d$sex)
  p_basic <- predict(glm(sick ~ age + sex, binomial, basic[train, ]), basic[!train, ], type = "response")
  y <- sick[!train]
  set.seed(seed)
  boot <- replicate(1000, {i <- c(sample(which(y), replace = TRUE), sample(which(!y), replace = TRUE)); auc(p[i], y[i])})
  # How much worse does it get when one factor is shuffled between patients?
  base <- auc(p, y)
  drop <- sapply(factors, function(v) base - mean(replicate(10, {
    order <- sample(sum(!train))
    auc(predict_all(function(s) {s[[v]] <- s[[v]][order]; s}), y)
  })))
  list(row = data.frame(hospital = hospital, patients = length(y), sick = mean(y), auc = base, low = quantile(boot, .025), high = quantile(boot, .975),
                        auc_simple = auc(p_simple, y), auc_age_sex = auc(p_basic, y), predicted = mean(p), row.names = NULL), drop = drop)
}
