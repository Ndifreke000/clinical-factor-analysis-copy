# Download the four hospital files and clean them.
SOURCE <- "https://archive.ics.uci.edu/ml/machine-learning-databases/heart-disease/processed.%s.data"
MD5 <- c(cleveland = "2d91a8ff69cfd9616aa47b59d6f843db", hungarian = "22e96bee155b5973568101c93b3705f6",
         switzerland = "9a87f7577310b3917730d06ba9349e20", va = "4249d03ca7711e84f4444768c9426170")
HOSPITALS <- c(cleveland = "Cleveland", hungarian = "Budapest", switzerland = "Switzerland", va = "Long Beach")
COLUMNS <- c("age", "sex", "chest_pain", "blood_pressure", "cholesterol", "high_sugar", "resting_ecg", "max_heart_rate",
             "exercise_pain", "st_depression", "st_slope", "vessels", "thallium_scan", "disease")
LABELS <- c(age = "Age", sex = "Sex", chest_pain = "Type of chest pain", blood_pressure = "Resting blood pressure",
            cholesterol = "Cholesterol", high_sugar = "High blood sugar", resting_ecg = "Resting ECG",
            max_heart_rate = "Highest heart rate", exercise_pain = "Chest pain on exercise",
            st_depression = "ST depression on exercise", st_slope = "ST slope on exercise",
            vessels = "Blocked vessels seen on X-ray", thallium_scan = "Thallium scan")

download_data <- function(dir = "data") {
  dir.create(dir, showWarnings = FALSE)
  for (h in names(MD5)) {
    file <- file.path(dir, paste0(h, ".data"))
    if (!file.exists(file)) download.file(sprintf(SOURCE, h), file, quiet = TRUE, mode = "wb")
    if (unname(tools::md5sum(file)) != MD5[[h]]) stop(file, " is not the file this analysis was written for. Delete it and try again.")
  }
}

# A cholesterol or blood pressure of 0 is impossible, so it means "not measured".
clean <- function(raw, hospital) {
  names(raw) <- COLUMNS
  raw[raw == -9] <- NA
  raw$cholesterol[which(raw$cholesterol == 0)] <- NA
  raw$blood_pressure[which(raw$blood_pressure == 0)] <- NA
  pick <- function(x, codes, words) factor(words[match(x, codes)], levels = words)
  raw$sex <- pick(raw$sex, 0:1, c("female", "male"))
  raw$chest_pain <- pick(raw$chest_pain, c(3, 1, 2, 4), c("not heart pain", "typical angina", "atypical angina", "no symptoms"))
  raw$high_sugar <- pick(raw$high_sugar, 0:1, c("no", "yes"))
  raw$resting_ecg <- pick(raw$resting_ecg, 0:2, c("normal", "ST-T change", "enlarged heart"))
  raw$exercise_pain <- pick(raw$exercise_pain, 0:1, c("no", "yes"))
  raw$st_slope <- pick(raw$st_slope, 1:3, c("up", "flat", "down"))
  raw$thallium_scan <- pick(raw$thallium_scan, c(3, 6, 7), c("normal", "fixed defect", "reversible defect"))
  raw$disease <- factor(ifelse(raw$disease > 0, "yes", "no"), levels = c("no", "yes"))
  raw$hospital <- factor(hospital, levels = unname(HOSPITALS))
  raw
}

load_data <- function(dir = "data") {
  parts <- lapply(names(MD5), function(h)
    clean(read.csv(file.path(dir, paste0(h, ".data")), header = FALSE, na.strings = "?"), HOSPITALS[[h]]))
  all <- unique(do.call(rbind, parts))  # two rows are exact copies
  rownames(all) <- NULL
  all
}
