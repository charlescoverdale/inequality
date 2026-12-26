# How often do the two 95% intervals from iq_gini() contain the true Gini?
# Writes the table in section 3 of the paper. Run from the package root
# (takes several minutes):
#   Rscript paper/coverage.R

suppressPackageStartupMessages(devtools::load_all(".", quiet = TRUE))
set.seed(20261226)

samples <- 1000
draws <- 400

# Each case: a label, a generator, and the true Gini of the distribution
cases <- list(
  list("Lognormal (sigma = 0.8)", function(n) rlnorm(n, 0, 0.8), 2 * pnorm(0.8 / sqrt(2)) - 1),
  list("Lognormal (sigma = 1.4)", function(n) rlnorm(n, 0, 1.4), 2 * pnorm(1.4 / sqrt(2)) - 1),
  list("Pareto", function(n) runif(n)^(-1 / 2.5), 1 / (2 * 2.5 - 1))
)

covers <- function(g, true) g$ci_lower <= true && true <= g$ci_upper

rows <- list()
for (case in cases) {
  for (n in c(100, 500)) {
    hits <- replicate(samples, {
      x <- case[[2]](n)
      c(covers(iq_gini(x, ci = TRUE, method = "asymptotic"), case[[3]]),
        covers(iq_gini(x, ci = TRUE, R = draws), case[[3]]))
    })
    pct <- sprintf("%.1f", 100 * rowMeans(hits))
    rows[[length(rows) + 1]] <- data.frame(
      Distribution = case[[1]], `Sample size` = n,
      Asymptotic = pct[1], Bootstrap = pct[2], check.names = FALSE
    )
    cat(case[[1]], n, pct, "\n")
  }
}
write.csv(do.call(rbind, rows), "paper/rj_submit/tables/coverage.csv",
          row.names = FALSE, quote = FALSE)
