# How often do the package's 95% intervals hold the true value?
#
# Run from the package root:
#   Rscript paper/coverage.R          simulate (an hour or more), write the tables
#   Rscript paper/coverage.R tables   write the tables from the saved results
#
# `Rscript paper/coverage.R Lognormal` does only the designs for that population
# and stops, so that two can run at the same time ("Heavy tail" is the other).
#
# Results are saved after each design in paper/tables/coverage-raw.csv. A second
# run does only the designs that are not in that file, so delete it to start
# again. A shorter study at the end, of populations with more very low or very high
# incomes, is in coverage-tails.csv, and works the same way.
# The tables for the paper go to paper/rj_submit/tables/, and those in
# ?iq_intervals to paper/tables/coverage-help.txt, from where roxygen2 copies them.
#
# Each interval uses 199 bootstrap samples, not the package's default of 1,000,
# to save time. Davidson and Flachaire (2007) also use 199 in their simulations.
#
# To save time each sample goes through .intervals() once, with every measure in
# it. The exported functions call the same code, and the tests check that they
# give the same limits. The study also counts the samples for which the exported
# function would give a warning about its interval.

suppressPackageStartupMessages(devtools::load_all(".", quiet = TRUE))
only_tables <- "tables" %in% commandArgs(TRUE)
one_population <- intersect(commandArgs(TRUE), c("Lognormal", "Heavy tail"))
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
  c("P90/P10" = Q(0.9) / Q(0.1), "P99/P50" = Q(0.99) / Q(0.5),
    "Poverty headcount" = 0.2, "Poverty gap" = fgt(1), "Poverty severity" = fgt(2))
}

lognormal <- local({
  s <- 0.8
  Q <- function(u) qlnorm(u, 0, s)
  list(name = "Lognormal", Q = Q, true = c(
    "Gini" = 2 * pnorm(s / sqrt(2)) - 1, "Theil T" = s^2 / 2, "Theil L" = s^2 / 2,
    "Atkinson (0.5)" = 1 - exp(-s^2 / 4), "Atkinson (2)" = 1 - exp(-s^2),
    "Atkinson (3)" = 1 - exp(-1.5 * s^2),
    "Hoover" = 2 * pnorm(s / 2) - 1,
    lorenz_values(function(p) pnorm(qnorm(p) - s)), other_values(Q)))
})

# Log-logistic with shape 2.5: the top follows a Pareto law with index 2.5
heavy <- local({
  a <- 2.5
  Q <- function(u) (u / (1 - u))^(1 / a)
  L <- function(p) pbeta(p, 1 + 1 / a, 1 - 1 / a)
  moment <- function(k) (pi * k / a) / sin(pi * k / a)
  mean <- moment(1)
  below_mean <- mean^a / (1 + mean^a)
  list(name = "Heavy tail", Q = Q, true = c(
    "Gini" = 1 / a,
    "Theil T" = (digamma(1 + 1 / a) - digamma(1 - 1 / a)) / a - log(mean),
    "Theil L" = log(mean),
    "Atkinson (0.5)" = 1 - moment(0.5)^2 / mean,
    "Atkinson (2)" = 1 - 1 / (moment(-1) * mean),
    "Atkinson (3)" = 1 - 1 / (sqrt(moment(-2)) * mean),
    "Hoover" = below_mean - L(below_mean),
    lorenz_values(L), other_values(Q)))
})

# How likely people are to answer, given their rank `u` in the population, from 0 to
# 1, and a random number `z` for things that have nothing to do with income. The
# weight is one over that chance.
chances <- list(
  none  = function(u, z, Q) rep(1, length(u)),
  # Between 0.2 and 1, and higher for richer people, or lower
  rises = function(u, z, Q) 0.2 + 0.4 * u + 0.4 * z,
  falls = function(u, z, Q) 0.2 + 0.4 * (1 - u) + 0.4 * z,
  # 1 in 2 at the median, 1 in 5 at four times the median
  steep = function(u, z, Q) 1 / (1 + Q(u) / Q(0.5)),
  # A third of people, whatever their income, are ten times harder to reach, so
  # about 1 row in 20 stands for a third of the population
  few   = function(u, z, Q) ifelse(z < 1 / 3, 0.1, 1)
)

# A sample of n people who answered
draw_sample <- function(n, Q, weights) {
  if (weights == "none") return(list(x = sort(Q(runif(n))), w = rep(1, n)))
  u <- chance <- numeric(0)
  while (length(u) < n) {
    try_u <- runif(4 * n)
    p <- chances[[weights]](try_u, runif(4 * n), Q)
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
  "Atkinson (0.5)" = .atkinson(0.5), "Atkinson (2)" = .atkinson(2),
  "Atkinson (3)" = .atkinson(3),
  "Palma ratio" = .palma, "Hoover" = .hoover, "Bottom 50% share" = .share(0, 0.5),
  "P50-P90 share" = .share(0.5, 0.9), "P90-P99 share" = .share(0.9, 0.99),
  "Top 1% share" = .share(0.99, 1),
  "Poverty gap" = .fgt(line, 1), "Poverty severity" = .fgt(line, 2)
)
plain <- list("P90/P10" = .percentile_ratio(c(0.1, 0.9)),
              "P99/P50" = .percentile_ratio(c(0.5, 0.99)))

# Would the exported function warn about its interval? One answer for each measure
warned <- function(d, line) {
  s <- .sample(d$x, d$w)
  warns <- function(...) {
    tryCatch({
      list(...)
      FALSE
    }, warning = function(w) TRUE)
  }
  small <- warns(.warn_few(s, 30))
  middling <- warns(.warn_few(s, 200))
  share <- function(from, to) middling || warns(.warn_parts("", .people_in(s, from, to)))
  ratio <- function(probs) warns(.warn_few(s, 30, top = FALSE), .warn_beyond(s, probs, 0.95))
  poor <- .people_in(s, 0, sum(s$p[s$x < line]))
  poverty <- warns(.warn_few(s, 30, top = FALSE)) || poor < 10 - 1e-6
  c("Gini" = small, "Theil T" = middling, "Theil L" = small, "Atkinson (0.5)" = middling,
    "Atkinson (2)" = middling || warns(.warn_epsilon(2, s)), "Atkinson (3)" = TRUE,
    "Palma ratio" = middling, "Hoover" = small,
    "Bottom 50% share" = share(0, 0.5), "P50-P90 share" = share(0.5, 0.9),
    "P90-P99 share" = share(0.9, 0.99), "Top 1% share" = share(0.99, 1),
    "P90/P10" = ratio(c(0.1, 0.9)), "P99/P50" = ratio(c(0.5, 0.99)),
    "Poverty headcount" = FALSE, "Poverty gap" = poverty, "Poverty severity" = poverty,
    "Gini, percentile bootstrap" = FALSE)
}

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

simulate <- function(pop, n, weights, wanted, samples) {
  start <- Sys.time()
  hits <- vapply(seq_len(samples), function(i) {
    d <- draw_sample(n, pop$Q, weights)
    c(one_sample(d, pop, wanted), warned(d, pop$Q(0.2))[wanted])
  }, numeric(2 * length(wanted)))
  hits <- matrix(hits, nrow = 2 * length(wanted))
  message(pop$name, ", n = ", n, ", weights: ", weights, ", ",
          round(difftime(Sys.time(), start, units = "secs")), " seconds")
  first <- seq_along(wanted)
  data.frame(population = pop$name, n = n, weights = weights, measure = wanted,
             samples = samples, held = rowSums(hits[first, , drop = FALSE]),
             warned = rowSums(hits[-first, , drop = FALSE]))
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

sizes <- c(30, 50, 200, 1000)
grid <- function(weights) {
  expand.grid(population = c("Lognormal", "Heavy tail"), weights = weights, n = sizes,
              measure = "all", stringsAsFactors = FALSE)
}
# The seed goes by the place in this list, so add new designs at the end
designs <- rbind(grid(c("none", "rises")),
                 # How many people does the top 1% need?
                 data.frame(population = c("Lognormal", "Heavy tail"),
                            weights = "none", n = 5000, measure = "Top 1% share"),
                 grid(c("falls", "steep", "few")))
all_measures <- c(names(lognormal$true), "Gini, percentile bootstrap")

if (!only_tables) {
  if (!file.exists("paper/tables/davidson-check.csv")) {
    set.seed(20261228)
    check <- lapply(davidson, function(k) {
      pop <- list(name = k[[1]], Q = k[[2]], true = c("Gini" = k[[3]]))
      r <- simulate(pop, 100, "none", "Gini", 1000)
      data.frame(population = k[[1]], published = k[[4]], here = r$held / r$samples)
    })
    write.csv(do.call(rbind, check), "paper/tables/davidson-check.csv", row.names = FALSE)
  }
  for (i in seq_len(nrow(designs))) {
    d <- designs[i, ]
    if (length(one_population) && d$population != one_population) next
    raw <- if (file.exists(raw_file)) read.csv(raw_file)
    if (any(raw$population == d$population & raw$n == d$n & raw$weights == d$weights)) next
    set.seed(20261228 + i)
    new <- simulate(if (d$population == "Lognormal") lognormal else heavy, d$n,
                    d$weights, if (d$measure == "all") all_measures else d$measure, 1000)
    write.table(new, raw_file, append = !is.null(raw), sep = ",", row.names = FALSE,
                col.names = is.null(raw))
  }
  if (length(one_population)) quit("no")
}

# ---- More very low, or very high, incomes ----------------------------------------

# Dagum incomes with Q(u) = (u^(-1/p) - 1)^(-1/a). Near zero the share of people
# with less than x goes as x^k, with k = a p. The log-logistic is the case p = 1.
dagum <- function(k, a = 3.5) {
  p <- k / a
  moment <- function(m) exp(lgamma(p + m / a) + lgamma(1 - m / a) - lgamma(p))
  Q <- function(u) (u^(-1 / p) - 1)^(-1 / a)
  # The same moments, added up from the quantiles
  for (m in c(-0.5, -1, 1)) {
    stopifnot(abs(integrate(function(u) Q(u)^m, 0, 1, rel.tol = 1e-8, subdivisions = 1e4)$value /
                    moment(m) - 1) < 1e-4)
  }
  list(name = paste0("Dagum, k = ", k), Q = Q,
       true = c("Atkinson (1.5)" = 1 - moment(-0.5)^-2 / moment(1),
                "Atkinson (2)" = 1 - moment(-1)^-1 / moment(1)),
       # Share of people with less than a tenth of the median income
       poor = (1 + (Q(0.5) / 10)^-a)^-p)
}
tail_populations <- list(
  list(name = "Lognormal", Q = lognormal$Q, true = 1 - exp(-0.8^2 / 2 * c(1.5, 2)),
       poor = pnorm(log(0.1) / 0.8)),
  modifyList(dagum(2.5, 2.5), list(name = "Heavy tail")), dagum(1.6), dagum(1.2)
)
tail_designs <- rbind(
  expand.grid(population = 1:4, n = c(200, 1000, 5000)),
  data.frame(population = 0, n = c(200, 1000, 5000)) # The Gini, log-logistic, shape 1.5
)
tail_file <- "paper/tables/coverage-tails.csv"
if (!only_tables) {
  for (i in seq_len(nrow(tail_designs))) {
    done <- if (file.exists(tail_file)) read.csv(tail_file)
    n <- tail_designs$n[i]
    top <- tail_designs$population[i] == 0
    pop <- if (top) {
      list(name = "Log-logistic, 1.5", Q = function(u) (u / (1 - u))^(1 / 1.5), true = 1 / 1.5)
    } else {
      tail_populations[[tail_designs$population[i]]]
    }
    if (any(done$population == pop$name & done$n == n)) next
    set.seed(20261300 + i)
    index <- if (top) list(.gini_corrected) else list(.atkinson(1.5), .atkinson(2))
    counts <- rowSums(replicate(1000, {
      d <- draw_sample(n, pop$Q, "none")
      i <- .intervals(d, index, draws, 0.95)
      warned <- if (top) FALSE else .lower_tail(.sample(d$x, d$w)) < c(1, 2)
      c(holds(i$lower, i$upper, pop$true), warned)
    }))
    k <- length(index)
    new <- data.frame(population = pop$name, n = n,
                      measure = if (top) "Gini" else c("Atkinson (1.5)", "Atkinson (2)"),
                      samples = 1000, held = counts[1:k], warned = counts[k + 1:k])
    message(pop$name, ", n = ", n)
    write.table(new, tail_file, append = !is.null(done), sep = ",", row.names = FALSE,
                col.names = is.null(done))
  }
}

# ---- Tables --------------------------------------------------------------------

raw <- read.csv(raw_file)
stopifnot(nrow(raw) == 40 * length(all_measures) + 2, raw$samples == 1000,
          !anyDuplicated(raw[c("population", "n", "weights", "measure")]))
raw$coverage <- 100 * raw$held / raw$samples
raw$warned <- 100 * raw$warned / raw$samples
dir.create("paper/rj_submit/tables", showWarnings = FALSE)
main <- raw[c("measure", "population", "weights", "n", "coverage", "warned")]
write.csv(main, "paper/rj_submit/tables/coverage.csv", row.names = FALSE)
stopifnot(file.copy("paper/tables/davidson-check.csv", "paper/rj_submit/tables/davidson.csv",
                    overwrite = TRUE))

# One number from the study
at <- function(measure, population, n, weights = "none", what = "coverage") {
  x <- main[[what]][main$measure == measure & main$population == population &
                      main$n == n & main$weights == weights]
  stopifnot(length(x) == 1)
  x
}
say <- function(...) paste0(formatC(at(...), format = "f", digits = 0), "%")

tails <- read.csv(tail_file)
stopifnot(nrow(tails) == 4 * 3 * 2 + 3, tails$samples == 1000,
          !anyDuplicated(tails[c("population", "n", "measure")]))
tails$coverage <- 100 * tails$held / tails$samples
tails$warned <- 100 * tails$warned / tails$samples
poor <- vapply(tail_populations, function(p) 100 * p$poor, numeric(1))
names(poor) <- vapply(tail_populations, function(p) p$name, character(1))
tails$poor <- poor[tails$population] # % of people below a tenth of the median income
write.csv(tails[c("population", "n", "measure", "coverage", "warned", "poor")],
          "paper/rj_submit/tables/coverage-tails.csv", row.names = FALSE)
tail_at <- function(population, n, measure = "Atkinson (2)", what = "coverage") {
  x <- tails[[what]][tails$population == population & tails$n %in% n & tails$measure == measure]
  stopifnot(length(x) == length(n))
  x
}
say_tail <- function(...) paste0(formatC(tail_at(...), format = "f", digits = 0), "%")

# The tables in ?iq_intervals
populations <- c("Lognormal", "Heavy tail")
schemes <- c("rises", "falls", "steep", "few")
shown <- setdiff(all_measures, "Gini, percentile bootstrap")
line <- function(...) paste0("  ", paste(..., sep = " \\tab ", collapse = " \\tab "), " \\cr")
whole <- function(x) formatC(x, format = "f", digits = 0)
help_table <- function(head, labels, cells) {
  stopifnot(length(head[[1]]) == ncol(cells) + 1, length(labels) == nrow(cells))
  rows <- vapply(seq_along(labels), function(i) line(c(labels[i], whole(cells[i, ]))), character(1))
  c(paste0("\\tabular{l", strrep("r", ncol(cells)), "}{"), vapply(head, line, character(1)), rows, "}")
}
over <- function(across) c("", unlist(lapply(populations, function(p) c(p, rep("", length(across) - 1)))))
each <- function(rows, across, f) {
  t(vapply(rows, function(r) unlist(lapply(populations, function(p) {
    vapply(across, function(a) f(r, p, a), numeric(1))
  })), numeric(2 * length(across))))
}
no_weights <- help_table(list(over(sizes), c("People", sizes, sizes)), shown,
                         each(shown, sizes, function(m, p, n) at(m, p, n)))
with_weights <- help_table(list(over(schemes), c("Weights", schemes, schemes)), shown,
                           each(shown, schemes, function(m, p, w) at(m, p, 200, w)))
the_gini <- help_table(list(over(sizes), c("People", sizes, sizes)),
                       c(rbind(schemes, paste0("(warned, ", schemes, ")"))),
                       each(c(rbind(schemes, paste0("warned ", schemes))), sizes, function(w, p, n) {
                         at("Gini", p, n, sub("warned ", "", w), if (grepl("warned", w)) "warned" else "coverage")
                       }))

# What the text below says, checked. Measures with a caution of their own are left out.
cautioned <- c("Theil T", "Top 1% share", "P99/P50", "Atkinson (3)", "Gini, percentile bootstrap")
quiet <- main[main$warned < 50 & !main$measure %in% cautioned, ]
worst <- quiet$weights == "steep" & quiet$population == "Heavy tail"
lowest <- function(rows) floor(min(quiet$coverage[rows]))
stopifnot(
  # "no better than with 30"
  at("Atkinson (3)", "Heavy tail", 1000) < at("Atkinson (3)", "Heavy tail", 30) + 2,
  # "always" at 200 people, "seldom" at 1,000
  main$warned[main$measure == "Gini" & main$weights == "steep" & main$n == 200] > 99,
  main$warned[main$measure == "Gini" & main$weights == "steep" & main$n == 1000] < 10,
  # "at least 98%" and "80%" of samples warned, and "1.5 did well"
  tail_at("Dagum, k = 1.2", c(200, 1000, 5000), what = "warned") >= 98,
  tail_at("Dagum, k = 1.6", c(200, 1000, 5000), what = "warned") >= 80,
  tails$coverage[tails$measure == "Atkinson (1.5)"] > 92
)

writeLines(c(
  "@section How often they were right:",
  "The tables show how often, in percent, a 95% interval held the true value, by the",
  "number of people in the sample. Each figure comes from 1,000 samples, so it can be",
  "off by a point or two. The lognormal population has a Gini of 0.43. The other is",
  "log-logistic with shape 2.5 and a Gini of 0.40, and very high incomes are more common",
  "in it. The poverty line is the 20th percentile. A sample that gave no interval counts",
  "as a miss.", "",
  no_weights, "",
  "With weights it matters who answers the survey. This table is for 200 people. The",
  "weight is one over the chance of answering, and there are four kinds of survey:",
  "* **rises**: the chance rises with income, from between 0.2 and 0.6 for the poorest to",
  "  between 0.6 and 1 for the richest",
  "* **falls**: the same, but it falls with income",
  "* **steep**: it falls fast, from 1 in 2 at the median to 1 in 5 at four times the median",
  "* **few**: it has nothing to do with income, but a third of people are ten times harder",
  "  to reach, so about 1 row in 20 stands for a third of the population", "",
  with_weights, "",
  "The Gini in the same surveys by sample size. The rows in brackets show in what percentage",
  "of samples `iq_gini()` gave a warning:", "",
  the_gini, "",
  paste0("The percentile bootstrap, which earlier versions used, held the true Gini ",
         say("Gini, percentile bootstrap", "Lognormal", 30), " of the time with 30 people and ",
         say("Gini, percentile bootstrap", "Lognormal", 200), " with 200, in the lognormal population without weights."),
  "", "@section When to be careful:",
  paste0("* **Surveys that rich people are less likely to answer.** A few rows with large weights ",
         "then stand for the top, and most intervals are too narrow. With 200 people and a chance ",
         "that falls fast (\"steep\"), the interval for the Gini was right ",
         say("Gini", "Lognormal", 200, "steep"), " (lognormal) and ", say("Gini", "Heavy tail", 200, "steep"),
         " (heavy tail) of the time, and with 1,000 people ", say("Gini", "Lognormal", 1000, "steep"), " and ",
         say("Gini", "Heavy tail", 1000, "steep"), ". The functions warn when the highest incomes have large ",
         "weights and the sample is small for that. Here they always did with 200 people, and ",
         "seldom with 1,000, although the heavy tail still needed it. The rule was found by trial."),
  paste0("* **Theil T**, and any generalised entropy index with a higher alpha, when the top ",
         "incomes have a heavy tail. With 1,000 people and no weights the interval was still right only ",
         say("Theil T", "Heavy tail", 1000), " of the time. There is no warning for this in samples of 200 or more."),
  paste0("* **The share of a small group at the top or bottom.** The top 1% of 200 people is 2 people, and ",
         "the interval was right ", say("Top 1% share", "Lognormal", 200), " (lognormal) and ",
         say("Top 1% share", "Heavy tail", 200), " (heavy tail) of the time. With 1,000 people, and ",
         "so 10 at the top, it was ", say("Top 1% share", "Lognormal", 1000), " and ",
         say("Top 1% share", "Heavy tail", 1000), ", and with 5,000 it was ",
         say("Top 1% share", "Lognormal", 5000), " and ", say("Top 1% share", "Heavy tail", 5000),
         ". `iq_shares()` warns when a part has fewer than about 10."),
  paste0("* **Percentile ratios far from the middle.** With 50 people there is hardly anyone above P99, and ",
         "the interval for P99/P50 was right ", say("P99/P50", "Lognormal", 50), " and ",
         say("P99/P50", "Heavy tail", 50), " of the time. `iq_percentile_ratio()` warns when fewer than ",
         "3 people are beyond a percentile, or more for a level above 95%."),
  paste0("* **The Gini when very high incomes are more common than in these tables.** In a ",
         "log-logistic population with shape 1.5 the interval was right ",
         say_tail("Log-logistic, 1.5", 200, "Gini"), " of the time with 200 people, ",
         say_tail("Log-logistic, 1.5", 1000, "Gini"), " with 1,000 and ",
         say_tail("Log-logistic, 1.5", 5000, "Gini"), " with 5,000. There is no warning for this."),
  paste0("* **The Atkinson index with a high `epsilon`.** It rests on the very lowest incomes. For ",
         "Atkinson (3) and the heavy tail the interval was right ",
         say("Atkinson (3)", "Heavy tail", 1000), " of the time with 1,000 people, no better than with 30. ",
         "Where very low incomes are more common, 2 is too high as well. In two Dagum populations, ",
         "where ", formatC(poor[["Dagum, k = 1.6"]], format = "f", digits = 1), "% and ",
         formatC(poor[["Dagum, k = 1.2"]], format = "f", digits = 1),
         "% of people have less than a tenth of the median income, the interval for Atkinson (2) was right ",
         say_tail("Dagum, k = 1.6", 1000), " and ", say_tail("Dagum, k = 1.2", 1000),
         " of the time with 1,000 people, and ", say_tail("Dagum, k = 1.6", 5000), " and ",
         say_tail("Dagum, k = 1.2", 5000), " with 5,000. In the tables above ",
         formatC(poor[["Lognormal"]], format = "f", digits = 1), "% and ",
         formatC(poor[["Heavy tail"]], format = "f", digits = 1), "% have so little. Atkinson (1.5) did ",
         "well in all four. `iq_atkinson()` always warns above 2, and from 1 to 2 when too many of the ",
         "lowest tenth of incomes in your sample are close to zero for the `epsilon` you chose. For ",
         "Atkinson (2) it did so in at least 80% of samples from the first Dagum population and 98% ",
         "from the second."),
  "* **Poverty** when fewer than about 10 people in the sample are below the line.", "",
  "The functions also warn below 30 people for the Gini, Theil L, the Hoover index, percentile",
  "ratios and poverty, and below 200 for everything else. Uneven weights count",
  "as fewer people: the number is the sum of the weights, squared, over the sum of the",
  "squared weights.", "",
  "Leave out Theil T, P99/P50, the top 1% and Atkinson (3). Then, wherever fewer than half of the",
  sprintf("samples gave a warning, the intervals were right at least %d%% of the time without weights",
          lowest(quiet$weights == "none")),
  sprintf("and %d%% with them, except in the \"steep\" survey with the heavy tail, where it was %d%%.",
          lowest(quiet$weights != "none" & !worst), lowest(worst)),
  "No warning is not a promise: nothing in a sample shows that it holds no rich people."
), "paper/tables/coverage-help.txt")
