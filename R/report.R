suppressPackageStartupMessages({library(ggplot2); library(jsonlite)})
BLUE <- "#1f2f86"; ORANGE <- "#d9441a"; INK <- "#0f1220"
look <- theme_minimal(base_size = 12) + theme(panel.grid.minor = element_blank(), plot.title = element_text(face = "bold", colour = INK),
  plot.title.position = "plot", axis.text = element_text(colour = INK), plot.background = element_rect(fill = "white", colour = NA))
pct <- function(x) paste0(round(100 * x), "%")
p_text <- function(p) ifelse(p < 0.001, "under 0.001", sprintf("%.3f", p))
row_md <- function(...) paste0("| ", paste(..., sep = " | "), " |")

term_name <- function(term) {
  for (v in names(LABELS)) if (startsWith(term, v)) {
    level <- substring(term, nchar(v) + 1)
    return(if (nzchar(level)) paste0(LABELS[[v]], ": ", level) else LABELS[[v]])
  }
  term
}

write_report <- function(out, r) {
  save <- function(name, plot, h) ggsave(file.path(out, name), plot, width = 7.5, height = h, dpi = 150)
  g <- as.data.frame(as.table(r$gaps))
  names(g) <- c("hospital", "column", "share")
  g$column <- factor(LABELS[as.character(g$column)], levels = LABELS[names(sort(r$missing))])
  save("gaps.png", ggplot(g, aes(hospital, column, fill = share)) + geom_tile(colour = "white", linewidth = 1) +
    geom_text(aes(label = pct(share), colour = share > .5), size = 3.4) + scale_fill_gradient(low = "#eef0f8", high = BLUE, guide = "none") +
    scale_colour_manual(values = c(INK, "white"), guide = "none") + labs(title = "How much is missing", x = NULL, y = NULL) + look + theme(panel.grid = element_blank()), 5)
  i <- r$importance
  i$name <- factor(LABELS[i$factor], levels = rev(LABELS[i$factor]))
  save("importance.png", ggplot(i, aes(drop, name)) + geom_vline(xintercept = 0, colour = "#8b90a3") + geom_linerange(aes(xmin = worst, xmax = best), colour = "#8b90a3") +
    geom_point(colour = BLUE, size = 3) + labs(title = "What the model needs most", subtitle = "Fall in AUC when one factor is shuffled. Dot: average. Line: lowest to highest hospital.", x = NULL, y = NULL) + look, 4.6)
  o <- r$odds
  o$name <- vapply(o$term, term_name, "")
  numeric_terms <- o$term %in% names(LABELS)
  o$clear <- r$tests$p_adjusted[match(vapply(o$term, function(t) names(LABELS)[startsWith(t, names(LABELS))][1], ""), r$tests$factor)] < 0.05 & (o$low > 1 | o$high < 1)
  shown <- o[!numeric_terms, ]
  save("odds.png", ggplot(shown, aes(odds, reorder(name, odds), colour = clear)) + geom_vline(xintercept = 1, colour = "#8b90a3") +
    geom_linerange(aes(xmin = low, xmax = high), linewidth = .8) + geom_point(size = 3) + scale_x_log10() +
    scale_colour_manual(values = c(`FALSE` = "#8b90a3", `TRUE` = ORANGE), labels = c(`FALSE` = "could be luck", `TRUE` = "clear link"), name = NULL) +
    labs(title = "Odds of heart disease", subtitle = "1 means no difference. The line is the 95% range.", x = "Odds ratio", y = NULL) + look + theme(legend.position = "top"), 4.8)

  h <- r$hospitals
  clear <- r$tests$factor[r$tests$p_adjusted < 0.05]
  lines <- c("# Results", "", "Written by `run.R`. Every number below comes from the run.", "",
    sprintf("**%s patients, %s of them with heart disease.** Dropping every patient with a gap would leave %s (%s if the emptiest columns are left out first).",
            r$patients, pct(r$sick), r$no_gaps_all, r$no_gaps), "",
    "## The gaps", "", "![Missing values by hospital](gaps.png)", "",
    sprintf("%s are over half empty, so they are left out of everything below.", paste(LABELS[r$left_out], collapse = " and ")), "",
    "## Does the filling work?", "", "I hid a tenth of the known values, filled them in both ways and compared with the truth. Average of 20 tries.", "",
    row_md("Column", "Measure", "Simple fill", "MICE"), "|---|---|---|---|",
    row_md(LABELS[r$fill$column], ifelse(r$fill$kind == "share right", "guessed right, higher is better", "error, lower is better"),
           ifelse(r$fill$kind == "share right", pct(r$fill$simple), sprintf("%.2f", r$fill$simple)), ifelse(r$fill$kind == "share right", pct(r$fill$mice), sprintf("%.2f", r$fill$mice))), "",
    "Errors are in standard deviations, so 1.00 is no better than always guessing the average.", "",
    "## Which factors are linked with heart disease?", "",
    sprintf("Tested together, with the hospital taken into account, and corrected for %d tests. %d show a clear link: %s.", nrow(r$tests), length(clear), paste(sub("^([A-Z])([a-z])", "\\L\\1\\2", LABELS[clear], perl = TRUE), collapse = ", ")), "",
    row_md("Factor", "p-value", "Corrected p-value"), "|---|---|---|", row_md(LABELS[r$tests$factor], p_text(r$tests$p), p_text(r$tests$p_adjusted)), "",
    "![Odds ratios](odds.png)", "",
    "For the measured numbers, the odds change by this much for each unit:", "", row_md("Factor", "Odds ratio", "95% range"), "|---|---|---|",
    row_md(o$name[numeric_terms], sprintf("%.3f", o$odds[numeric_terms]), sprintf("%.3f to %.3f", o$low[numeric_terms], o$high[numeric_terms])), "",
    "## Does it work at a new hospital?", "", "A random forest learned from three hospitals and was tested on the fourth. AUC: 0.5 is guessing, 1 is perfect.", "",
    row_md("Tested on", "Patients", "Really sick", "Predicted sick", "AUC (95% range)", "With simple fill", "Age and sex only"), "|---|---|---|---|---|---|---|",
    row_md(h$hospital, h$patients, pct(h$sick), pct(h$predicted), sprintf("**%.2f** (%.2f to %.2f)", h$auc, h$low, h$high), sprintf("%.2f", h$auc_simple), sprintf("%.2f", h$auc_age_sex)), "",
    "![What the model needs most](importance.png)", "")
  writeLines(lines, file.path(out, "README.md"))
  r$gaps <- as.data.frame(r$gaps)
  write_json(r, file.path(out, "results.json"), pretty = TRUE, digits = 5, auto_unbox = TRUE)
}
