# How often do the package's 95% intervals hold the true value?
#
# Run from the package root:
#   Rscript paper/coverage.R          simulate (an hour or more), write the tables
#   Rscript paper/coverage.R tables   write the tables from the saved results
#
# Results are saved after each design in paper/tables/coverage-raw.csv. A second
# run does only the designs that are not in that file, so delete it to start
# again. The tables for the paper go to paper/rj_submit/tables/, and the one in
# ?iq_intervals to paper/tables/coverage-help.txt, from where roxygen2 copies it.
#
# Each interval uses 199 bootstrap samples, not the package's default of 1,000,
# to save time. Davidson and Flachaire (2007) also use 199 in their simulations.
#
# To save time each sample goes through .intervals() once, with every measure in
# it. The exported functions call the same code, and the tests check that they
# give the same limits.

suppressPackageStartupMessages(devtools::load_all(".", quiet = TRUE))
only_tables <- "tables" %in% commandArgs(TRUE)
raw_file <- "paper/tables/coverage-raw.csv"
draws <- 199

# ---- Two populations and their true values -----------------------------------

lorenz_values <- function(share_of_poorest) {
  L <- share_of_poorest
  c("Palma ratio" = (1 - L(0.9)) / L(0.4), "Bottom 50% share" = L(0.5),
    "P50-P90 share" = L(0.9) - L(0.5), "P90-P99 share" = L(0.99) - L(0.9),
    "Top 1% share" = 1 - L(0.99))
}
other_values <- function(Q) {
  line <- Q(0.2)
  fgt <- function(a) integrate(function(u) (1 - Q(u) / line)^a, 0, 0.2, rel.tol = 1e-9)$value
  c("P90/P10" = Q(0.9) / Q(0.1),
    "Poverty headcount" = 0.2, "Poverty gap" = fgt(1), "Poverty severity" = fgt(2))
}

lognormal <- local({
  s <- 0.8
  Q <- function(u) qlnorm(u, 0, s)
  list(name = "Lognormal", Q = Q, true = c(
    "Gini" = 2 * pnorm(s / sqrt(2)) - 1, "Theil T" = s^2 / 2, "Theil L" = s^2 / 2,
    "Atkinson (0.5)" = 1 - exp(-s^2 / 4),
    "Hoover" = 2 * pnorm(s / 2) - 1,
    lorenz_values(function(p) pnorm(qnorm(p) - s)), other_values(Q)))
})

# Log-logistic with shape 2.5: the top follows a Pareto law with index 2.5
heavy <- local({
  a <- 2.5
  Q <- function(u) (u / (1 - u))^(1 / a)
  L <- function(p) pbeta(p, 1 + 1 / a, 1 - 1 / a)
  mean <- (pi / a) / sin(pi / a)
  below_mean <- mean^a / (1 + mean^a)
  list(name = "Heavy tail", Q = Q, true = c(
    "Gini" = 1 / a,
    "Theil T" = (digamma(1 + 1 / a) - digamma(1 - 1 / a)) / a - log(mean),
    "Theil L" = log(mean),
    "Atkinson (0.5)" = 1 - (gamma(1 + 0.5 / a) * gamma(1 - 0.5 / a))^2 / mean,
    "Hoover" = below_mean - L(below_mean),
    lorenz_values(L), other_values(Q)))
})

# A sample of n. In the weighted design the chance of answering is between 0.2
# and 1, rises with income, and the weight is one over that chance.
draw_sample <- function(n, Q, weighted) {
  if (!weighted) return(list(x = sort(Q(runif(n))), w = rep(1, n)))
  u <- chance <- numeric(0)
  while (length(u) < n) {
    try_u <- runif(4 * n)
    p <- 0.2 + 0.4 * try_u + 0.4 * runif(4 * n)
    answers <- runif(4 * n) < p
    u <- c(u, try_u[answers])
    chance <- c(chance, p[answers])
  }
  o <- order(u[1:n])
  list(x = Q(u[1:n][o]), w = 1 / chance[1:n][o])
}

# ---- The simulation ------------------------------------------------------------

measures <- function(line) list(
  "Gini" = .gini_corrected, "Theil T" = .entropy(1), "Theil L" = .entropy(0),
  "Atkinson (0.5)" = .atkinson(0.5),
  "Palma ratio" = .palma, "Hoover" = .hoover, "Bottom 50% share" = .share(0, 0.5),
  "P50-P90 share" = .share(0.5, 0.9), "P90-P99 share" = .share(0.9, 0.99),
  "Top 1% share" = .share(0.99, 1),
  "Poverty gap" = .fgt(line, 1), "Poverty severity" = .fgt(line, 2)
)
plain <- list("P90/P10" = .percentile_ratio(c(0.1, 0.9)))

# 1 if the interval holds the true value, 0 if not, or if there is no interval
holds <- function(lower, upper, true) as.numeric(!is.na(lower) & lower <= true & true <= upper)

one_sample <- function(d, pop, wanted) {
  line <- pop$Q(0.2)
  m <- measures(line)
  m <- m[intersect(names(m), wanted)]
  most <- ifelse(names(m) %in% c("Theil T", "Theil L", "Palma ratio"), Inf, 1)
  p <- plain[intersect(names(plain), wanted)]
  i <- suppressWarnings(.intervals(d, m, draws, 0.95, most = most, plain = p))
  hit <- setNames(holds(i$lower, i$upper, pop$true[c(names(m), names(p))]), c(names(m), names(p)))
  if ("Poverty headcount" %in% wanted) {
    s <- .sample(d$x, d$w)
    h <- .fgt(line, 0)(s)
    w <- .wilson(s, h$value, .se(s, h$terms), 0.95)
    hit["Poverty headcount"] <- holds(w[1], w[2], 0.2)
  }
  if ("Gini, percentile bootstrap" %in% wanted) {
    i <- suppressWarnings(.intervals(d, list(), draws, 0.95, plain = list(.gini)))
    hit["Gini, percentile bootstrap"] <- holds(i$lower, i$upper, pop$true["Gini"])
  }
  hit[wanted]
}

simulate <- function(pop, n, weighted, wanted, samples) {
  start <- Sys.time()
  hits <- vapply(seq_len(samples), function(i) {
    one_sample(draw_sample(n, pop$Q, weighted), pop, wanted)
  }, numeric(length(wanted)))
  hits <- matrix(hits, nrow = length(wanted))
  message(pop$name, ", n = ", n, if (weighted) ", weighted", ": ",
          round(difftime(Sys.time(), start, units = "secs")), " seconds")
  data.frame(population = pop$name, n = n, weighted = weighted, measure = wanted,
             samples = samples, held = rowSums(hits))
}

# Davidson (2009), Table 2: coverage of 95% intervals for the Gini, n = 100
davidson <- list(
  list("Exponential", function(u) -log(u), 1 / 2, 0.943),
  list("Pareto, index 10", function(u) u^(-1 / 10), 1 / 19, 0.942),
  list("Pareto, index 5", function(u) u^(-1 / 5), 1 / 9, 0.937),
  list("Pareto, index 2", function(u) u^(-1 / 2), 1 / 3, 0.891),
  list("Lognormal, sigma 0.5", function(u) qlnorm(u, 0, 0.5), 2 * pnorm(0.5 / sqrt(2)) - 1, 0.949),
  list("Lognormal, sigma 1", function(u) qlnorm(u), 2 * pnorm(1 / sqrt(2)) - 1, 0.932),
  list("Lognormal, sigma 1.5", function(u) qlnorm(u, 0, 1.5), 2 * pnorm(1.5 / sqrt(2)) - 1, 0.888)
)

designs <- expand.grid(population = c("Lognormal", "Heavy tail"), weighted = c(FALSE, TRUE),
                       n = c(30, 50, 200, 1000), stringsAsFactors = FALSE)
designs$measure <- "all"
# How many people does the top 1% need?
designs <- rbind(designs, data.frame(population = c("Lognormal", "Heavy tail"),
                                     weighted = FALSE, n = 5000, measure = "Top 1% share"))
all_measures <- c(names(lognormal$true), "Gini, percentile bootstrap")

if (!only_tables) {
  if (!file.exists("paper/tables/davidson-check.csv")) {
    set.seed(20261228)
    check <- lapply(davidson, function(k) {
      pop <- list(name = k[[1]], Q = k[[2]], true = c("Gini" = k[[3]]))
      r <- simulate(pop, 100, FALSE, "Gini", 1000)
      data.frame(population = k[[1]], published = k[[4]], here = r$held / r$samples)
    })
    write.csv(do.call(rbind, check), "paper/tables/davidson-check.csv", row.names = FALSE)
  }
  raw <- if (file.exists(raw_file)) read.csv(raw_file)
  for (i in seq_len(nrow(designs))) {
    d <- designs[i, ]
    if (any(raw$population == d$population & raw$n == d$n & raw$weighted == d$weighted)) next
    set.seed(20261228 + i)
    raw <- rbind(raw, simulate(if (d$population == "Lognormal") lognormal else heavy, d$n,
                               d$weighted, if (d$measure == "all") all_measures else d$measure, 1000))
    write.csv(raw, raw_file, row.names = FALSE)
  }
}

# ---- Tables --------------------------------------------------------------------

raw <- read.csv(raw_file)
stopifnot(nrow(raw) == 16 * length(all_measures) + 2, raw$samples == 1000)
raw$coverage <- 100 * raw$held / raw$samples
dir.create("paper/rj_submit/tables", showWarnings = FALSE)
main <- raw[c("measure", "population", "weighted", "n", "coverage")]
write.csv(main, "paper/rj_submit/tables/coverage.csv", row.names = FALSE)
stopifnot(file.copy("paper/tables/davidson-check.csv", "paper/rj_submit/tables/davidson.csv",
                    overwrite = TRUE))

# The tables in ?iq_intervals
sizes <- c(30, 50, 200, 1000)
shown <- setdiff(all_measures, "Gini, percentile bootstrap")
line <- function(...) paste0("  ", paste(..., sep = " \\tab ", collapse = " \\tab "), " \\cr")
help_table <- function(weighted) {
  rows <- vapply(shown, function(m) {
    x <- main[main$measure == m & main$weighted == weighted & main$n %in% sizes, ]
    stopifnot(x$n == rep(sizes, each = 2))
    cells <- c(x$coverage[x$population == "Lognormal"], x$coverage[x$population == "Heavy tail"])
    line(c(m, formatC(cells, format = "f", digits = 0)))
  }, character(1))
  c("\\tabular{lrrrrrrrr}{",
    line(c("", "Lognormal", "", "", "", "Heavy tail", "", "", "")),
    line(c("People", sizes, sizes)), rows, "}")
}

at <- function(measure, population, n) {
  x <- main$coverage[main$measure == measure & main$population == population &
                       main$n == n & !main$weighted]
  stopifnot(length(x) == 1)
  paste0(formatC(x, format = "f", digits = 0), "%")
}
# The functions warn below these sizes (`needs` in R/). From there up the interval
# should be right about 90% of the time, except where the help says otherwise.
lowest <- 100
needs <- c("Gini" = 30, "Theil L" = 30, "Hoover" = 30, "P90/P10" = 30,
           "Poverty headcount" = 30, "Poverty gap" = 30, "Poverty severity" = 30,
           "Palma ratio" = 200, "Atkinson (0.5)" = 200, "Bottom 50% share" = 200,
           "P50-P90 share" = 200, "P90-P99 share" = 200)
for (m in names(needs)) {
  x <- main[main$measure == m & main$n >= needs[[m]], ]
  # In weighted samples of 30 too few people are below the poverty line
  if (grepl("gap|severity", m)) x <- x[!(x$weighted & x$n == 30), ]
  lowest <- min(lowest, x$coverage)
}
stopifnot(lowest >= 88)

writeLines(c(
  "@section How often they were right:",
  "The tables show how often, in percent, a 95% interval held the true value, by the",
  "number of people in the sample. Each figure comes from 1,000 samples, so it can be",
  "off by a point or two. The lognormal population has a Gini of 0.43. The other is",
  "log-logistic with shape 2.5 and a Gini of 0.40, and very high incomes are more common",
  "in it. The poverty line is the 20th percentile. A sample that gave no interval counts",
  "as a miss.", "",
  help_table(FALSE), "",
  "With weights, in samples where the chance of answering rises with income and varies",
  "from person to person, and the weight is one over that chance:", "",
  help_table(TRUE), "",
  paste0("The percentile bootstrap, which earlier versions used, held the true Gini ",
         at("Gini, percentile bootstrap", "Lognormal", 30), " of the time with 30 people and ",
         at("Gini, percentile bootstrap", "Lognormal", 200), " with 200, in the lognormal population."),
  "", "@section When to be careful:",
  paste0("* **Theil T**, and any generalised entropy index with a higher alpha, when the top ",
         "incomes have a heavy tail. With 1,000 people the interval was still right only ",
         at("Theil T", "Heavy tail", 1000), " of the time."),
  paste0("* **The share of a small group at the top.** The top 1% of 200 people is 2 people, and ",
         "the interval was right ", at("Top 1% share", "Lognormal", 200), " (lognormal) and ",
         at("Top 1% share", "Heavy tail", 200), " (heavy tail) of the time. With 1,000 people, and ",
         "so 10 at the top, it was ", at("Top 1% share", "Lognormal", 1000), " and ",
         at("Top 1% share", "Heavy tail", 1000), ", and with 5,000 it was ",
         at("Top 1% share", "Lognormal", 5000), " and ", at("Top 1% share", "Heavy tail", 5000),
         ". `iq_shares()` warns below about 10."),
  "* **Poverty** when fewer than about 10 people in the sample are below the line.", "",
  "The functions warn below 30 people for the Gini, Theil L, the Hoover index, percentile",
  "ratios and poverty, and below 200 for everything else. From there up, and apart from the",
  sprintf("cases above, every interval was right at least %d%% of the time. Uneven weights count", floor(lowest)),
  "as fewer people: the number is the sum of the weights, squared, over the sum of the",
  "squared weights."
), "paper/tables/coverage-help.txt")
