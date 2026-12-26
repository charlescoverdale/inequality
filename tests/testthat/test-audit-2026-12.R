# Each test pins a fault found in the December 2026 audit.

printed <- function(x) paste(cli::cli_fmt(print(x)), collapse = "\n")

test_that("income shares add to 1 and include the richest person", {
  x <- iq_sample_data("income")$income
  s <- sort(x)
  by_hand <- c(sum(s[1:500]), sum(s[501:900]), sum(s[901:990]), sum(s[991:1000])) / sum(s)
  got <- iq_shares(x)$shares$income_share
  expect_equal(got, by_hand)
  expect_equal(sum(got), 1)
  # Every sample size, whichever way the cumulative weights round
  totals <- vapply(2:200, function(n) sum(iq_shares(seq_len(n))$shares$income_share),
                   numeric(1))
  expect_equal(totals, rep(1, 199))
})

test_that("a person at a threshold is split between two segments", {
  expect_equal(iq_shares(rep(100, 7), breaks = c(0.5, 1))$shares$income_share, c(0.5, 0.5))
  expect_equal(iq_shares(rep(100, 10))$shares$income_share, c(0.5, 0.4, 0.09, 0.01))
  # Half of 1, 2, 3 is the poorest person and half of the next: (1 + 1) / 6
  expect_equal(iq_shares(1:3, breaks = c(0.5, 1))$shares$income_share, c(2, 4) / 6)
})

test_that("income shares do not depend on the order of tied rows", {
  x <- c(1, 2, 2, 2, 5)
  w <- c(1, 5, 1, 1, 2)
  # The bottom five of ten people hold 1 + 4 * 2 of a total of 25
  for (o in list(1:5, c(1, 3, 4, 2, 5), 5:1)) {
    s <- iq_shares(x[o], w[o], breaks = c(0.5, 1))$shares$income_share
    expect_equal(s, c(9, 16) / 25)
  }
})

test_that("intervals for a single segment do not fail", {
  s <- iq_shares(c(1, 5, 9, 20), breaks = 1, ci = TRUE, R = 20)$shares
  expect_equal(c(s$income_share, s$ci_lower, s$ci_upper), c(1, 1, 1))
})

test_that("the bootstrap standard error includes the variation in the weights", {
  set.seed(5)
  x <- rlnorm(400, 10, 0.6)
  w <- rlnorm(400)
  boot <- iq_gini(x, w, ci = TRUE, R = 500)$se
  # The jackknife is a separate route to the same standard error
  jack <- iq_gini(x, w, ci = TRUE, method = "asymptotic")$se
  expect_equal(boot / jack, 1, tolerance = 0.15)

  p <- iq_poverty(x, 15000, w, ci = TRUE, R = 1000)
  # Linearised standard error of a weighted proportion
  poor <- weighted.mean(x < 15000, w)
  se <- sqrt(sum(w^2 * ((x < 15000) - poor)^2)) / sum(w)
  width <- p$ci$headcount$upper - p$ci$headcount$lower
  expect_equal(width / (2 * qnorm(0.975) * se), 1, tolerance = 0.15)
})

test_that("every bootstrap draws people equally and keeps their weights", {
  set.seed(11)
  n <- 40
  x <- rlnorm(n, 10, 0.6)
  tax <- x * runif(n, 0.1, 0.4)
  w <- sample(c(1, 4), n, TRUE)
  R <- 60
  # Whole number weights are the same as repeated rows, so each resample can be
  # checked with the unweighted formula
  by_hand <- function(stat) {
    set.seed(3)
    v <- replicate(R, {
      i <- sample.int(n, n, TRUE, prob = rep(1 / n, n))
      stat(rep(i, w[i]))
    })
    unname(quantile(v, c(0.025, 0.975)))
  }
  conc <- function(y, by) {
    2 * mean(y * (rank(by) - 0.5)) / (length(y) * mean(y)) - 1
  }
  run <- function(f, ...) {
    set.seed(3)
    f(..., ci = TRUE, R = R)
  }

  h <- run(iq_poverty, x, 15000, w)$ci$headcount
  expect_equal(c(h$lower, h$upper), by_hand(function(i) mean(x[i] < 15000)))
  k <- run(iq_concentration, tax, x, w)
  expect_equal(c(k$ci_lower, k$ci_upper), by_hand(function(i) conc(tax[i], x[i])))
  kak <- run(iq_kakwani, x, tax, w)$kakwani_ci
  expect_equal(c(kak$lower, kak$upper),
               by_hand(function(i) conc(tax[i], x[i]) - conc(x[i], x[i])))
  g <- run(iq_compare, x, w)$table
  expect_equal(unlist(g[g$measure == "Gini", c("ci_lower", "ci_upper")], use.names = FALSE),
               by_hand(function(i) conc(x[i], x[i])))
  s <- run(iq_shares, x, w, breaks = c(0.5, 1))$shares
  half <- function(i) {
    y <- sort(x[i])
    approx(0:length(y), c(0, cumsum(y)) / sum(y), length(y) / 2)$y
  }
  expect_equal(c(s$ci_lower[1], s$ci_upper[1]), by_hand(half))
  t <- run(iq_theil, x, w)
  expect_equal(c(t$ci_lower, t$ci_upper), by_hand(function(i) {
    r <- x[i] / mean(x[i])
    mean(r * log(r))
  }))
})

test_that("rows with zero weight stay out of the bootstrap", {
  set.seed(1)
  b <- iq_gini(c(1, 2, 5, rep(900, 40)), c(1, 1, 1, rep(0, 40)), ci = TRUE, R = 100)
  set.seed(1)
  expect_equal(b$se, iq_gini(c(1, 2, 5), ci = TRUE, R = 100)$se)
})

test_that("growth is measured at the percentile it is labelled with", {
  p <- (1:100) / 100
  x0 <- 10 * (1:100)
  g <- iq_growth_incidence(x0, x0 * (1 + p), n_quantiles = 10)$gic
  expect_equal(g$quantile, seq(0.05, 0.95, 0.1))
  # Growth at rank p is p. The value at 0.05 is the mean of ranks 5 and 6.
  at <- function(z, p) (z[100 * p] + z[100 * p + 1]) / 2
  mid <- round(g$quantile, 2)
  expect_equal(g$growth, at(x0 * (1 + p), mid) / at(x0, mid) - 1)
  expect_lt(max(abs(g$growth - g$quantile)), 0.02)
})

test_that("one household does not set the top of the growth curve", {
  d <- iq_sample_data("panel")
  up <- d$income_t1
  up[which.max(up)] <- 10 * max(up)
  before <- iq_growth_incidence(d$income_t0, d$income_t1)
  expect_equal(iq_growth_incidence(d$income_t0, up)$gic, before$gic)
  ref <- quantile(d$income_t1, 0.975, type = 2) / quantile(d$income_t0, 0.975, type = 2) - 1
  expect_equal(before$gic$growth[20], unname(ref))
})

test_that("growth bins are printed with their real width", {
  d <- iq_sample_data("panel")
  out <- printed(iq_growth_incidence(d$income_t0, d$income_t1))
  expect_match(out, "bottom 5%")
  expect_match(out, "top 5%")
  expect_no_match(out, "decile")
  expect_match(printed(iq_growth_incidence(d$income_t0, d$income_t1, n_quantiles = 10)),
               "top 10%")
})

test_that("tied ranks share their average rank", {
  set.seed(4)
  income <- rlnorm(300, 10, 0.8)
  spend <- income * 0.05 + rnorm(300, 500, 100)
  fifth <- as.integer(cut(income, quantile(income, 0:5 / 5), include.lowest = TRUE))
  ref <- 2 * mean(spend * (rank(fifth) - 0.5) / 300) / mean(spend) - 1
  for (o in list(order(fifth, spend), order(fifth, -spend))) {
    expect_equal(iq_concentration(spend[o], fifth[o])$value, ref)
  }
  # With weights: 1 is alone at the bottom, the two tied rows share a rank of
  # (1 + 3 / 2) / 4
  expect_equal(iq_concentration(c(1, 2, 6), c(1, 2, 2), weights = c(1, 1, 2))$value,
               2 * (1 * 0.125 + 2 * 0.625 + 2 * 6 * 0.625) / 15 - 1)
})

test_that("tax measures do not depend on the order of households with equal income", {
  set.seed(4)
  pre <- c(rep(0, 200), rlnorm(800, 10, 0.7))
  tax <- c(-runif(200, 2000, 12000), 0.2 * pre[201:1000] + rnorm(800, 0, 300))
  conc <- function(v) 2 * mean(v * (rank(pre) - 0.5) / 1000) / mean(v) - 1
  post <- pre - tax
  gini <- function(v) 2 * sum(sort(v) * (seq_along(v) - 0.5)) / (length(v) * sum(v)) - 1
  for (o in list(order(pre, tax), order(pre, -tax))) {
    k <- iq_kakwani(pre[o], tax[o])
    expect_equal(k$kakwani, conc(tax) - gini(pre))
    expect_equal(k$reynolds_smolensky, gini(pre) - conc(post))
    expect_equal(k$reranking, gini(post) - conc(post))
  }
})

test_that("iq_decompose() accepts factor groups", {
  g <- iq_sample_data("grouped")
  res <- iq_decompose(g$income, factor(g$group))
  expect_equal(res$groups$mean_income, as.vector(tapply(g$income, g$group, mean)))
  # Between-group Theil T from the group means
  mu <- mean(g$income)
  m <- tapply(g$income, g$group, mean)
  share <- table(g$group) / nrow(g)
  expect_equal(res$between, sum(share * m / mu * log(m / mu)))
})

test_that("missing values are removed from the groups as well", {
  g <- iq_sample_data("grouped")
  x <- g$income
  x[5] <- NA
  group <- g$group
  group[700] <- NA
  w <- rep(c(1, 2), 500)
  w[990] <- NA
  ok <- !is.na(x) & !is.na(group) & !is.na(w)
  res <- iq_decompose(x, group, w, na.rm = TRUE)
  expect_equal(res$groups$n, as.vector(table(group[ok])))
  means <- vapply(split(which(ok), group[ok]),
                  function(i) weighted.mean(x[i], w[i]), numeric(1))
  expect_equal(res$groups$mean_income, unname(means))
  expect_true(is.finite(res$between) && is.finite(res$within))
  expect_error(iq_decompose(g$income, group), "group.*NA")
})

test_that("the Wagstaff index is the same whatever the scale of the bounds", {
  set.seed(1)
  income <- rlnorm(300, 10, 0.8)
  score <- 20 + 60 * plogis(as.numeric(scale(log(income))) + rnorm(300))
  mu <- mean(score)
  cc <- 2 * mean(score * (rank(income) - 0.5) / 300) / mu - 1
  ref <- cc * mu * (80 - 20) / ((80 - mu) * (mu - 20))
  got <- iq_concentration(score, income, correction = "wagstaff", bounds = c(20, 80))$value
  expect_equal(got, ref)
  unit <- (score - 20) / 60
  expect_equal(got, iq_concentration(unit, income, correction = "wagstaff")$value)
  # A binary outcome keeps the usual C / (1 - mu)
  sick <- as.numeric(score < 50)
  cb <- 2 * mean(sick * (rank(income) - 0.5) / 300) / mean(sick) - 1
  expect_equal(iq_concentration(sick, income, correction = "wagstaff")$value,
               cb / (1 - mean(sick)))
})

test_that("the bounded corrections stop on values outside the bounds", {
  x <- c(20, 35, 60, 80)
  for (corr in c("erreygers", "wagstaff")) {
    expect_error(iq_concentration(x, 1:4, correction = corr), "within")
    expect_no_error(iq_concentration(x, 1:4, correction = corr, bounds = c(0, 100)))
  }
  # Rounding error at a bound is not a value outside it
  expect_no_error(iq_concentration(c(0, 0.5, 1 + 1e-15), 1:3, correction = "erreygers"))
})

test_that("the S-Gini is exact in small samples for any delta", {
  for (delta in c(1.5, 2, 3, 5)) {
    expect_equal(iq_sgini(rep(100, 5), delta = delta)$value, 0)
  }
  # delta = 3: expected minimum of three draws, 1 - E[min] / mean
  x <- c(8, 13, 17, 23, 39)
  draws <- expand.grid(x, x, x)
  expect_equal(iq_sgini(x, delta = 3)$value, 1 - mean(do.call(pmin, draws)) / mean(x))
  y <- c(5, 1, 9, 14, 3)
  f <- c(2, 1, 3, 1, 4)
  expect_equal(iq_sgini(y, f, delta = 3)$value, iq_sgini(rep(y, f), delta = 3)$value)
  d <- iq_sample_data("income")$income
  expect_equal(iq_sgini(d, delta = 2)$value, iq_gini(d)$gini)
})

test_that("percentiles follow type 2 in stats::quantile()", {
  set.seed(8)
  for (n in c(3, 9, 10, 40, 101)) {
    x <- round(rlnorm(n, 3, 1), 1)
    for (p in list(c(90, 10), c(80, 20), c(50, 25))) {
      r <- iq_percentile_ratio(x, upper = p[1], lower = p[2])
      q <- quantile(x, p / 100, type = 2, names = FALSE)
      expect_equal(c(r$upper_value, r$lower_value), q)
    }
    expect_equal(iq_polarisation(x)$median, median(x))
  }
})

test_that("whole number weights give the same percentiles as repeated rows", {
  set.seed(9)
  for (i in 1:20) {
    x <- round(rlnorm(12, 3, 1), 1)
    f <- sample(0:4, 12, TRUE)
    long <- rep(x, f)
    r <- iq_percentile_ratio(x, f)
    expect_equal(c(r$lower_value, r$upper_value),
                 quantile(long, c(0.1, 0.9), type = 2, names = FALSE))
    expect_equal(iq_polarisation(x, f)$median, median(long))
    expect_equal(iq_polarisation(x, f)$wolfson, iq_polarisation(long)$wolfson)
  }
})

test_that("segment names and population shares show small segments", {
  s <- iq_shares(iq_sample_data("income")$income, breaks = c(0.9, 0.99, 0.999, 1))
  expect_equal(s$shares$segment, c("Bottom 90%", "P90-P99", "P99-P99.9", "Top 0.1%"))
  expect_match(printed(s), "Top 0.1%: .* \\(0.1% of population\\)")
  expect_equal(iq_shares(1:10)$shares$segment, c("Bottom 50%", "P50-P90", "P90-P99", "Top 1%"))
})

test_that("intervals are printed with their own level", {
  x <- iq_sample_data("income")$income
  out <- printed(iq_poverty(x, 20000, ci = TRUE, R = 20, level = 0.9))
  expect_match(out, "90% CIs")
  expect_no_match(out, "95%")
  expect_match(printed(iq_gini(x, ci = TRUE, R = 20, level = 0.975)), "97.5% CI")
})

test_that("undefined indices are NA with a warning", {
  x <- c(-100, 100)
  expect_warning(h <- iq_hoover(x, negatives = "keep")$value, "undefined")
  expect_warning(s <- iq_sgini(x, negatives = "keep")$value, "undefined")
  expect_warning(p <- iq_polarisation(x, negatives = "keep")$wolfson, "undefined")
  expect_warning(k <- iq_concentration(x, 1:2)$value, "undefined")
  expect_warning(w <- iq_concentration(c(1, 1), 1:2, correction = "wagstaff")$value, "undefined")
  expect_warning(g <- iq_gini(c(0, 0, 0))$gini, "undefined")
  expect_warning(l <- iq_lorenz(c(0, 0, 0))$gini, "undefined")
  expect_warning(t <- iq_kakwani(c(10, 20, 30), c(-1, 0, 1))$kakwani, "undefined")
  expect_true(all(is.na(c(h, s, p, k, w, g, l, t))))
  # A mean of zero that comes out as rounding error
  expect_warning(h <- iq_hoover(c(-0.1, -0.2, 0.3), negatives = "keep")$value, "undefined")
  expect_true(is.na(h))
  # Erreygers is defined for an outcome nobody has
  expect_equal(iq_concentration(c(0, 0, 0), 1:3, correction = "erreygers")$value, 0)
})

test_that("group names are printed as typed", {
  set.seed(1)
  x <- rlnorm(40, 10, 0.5)
  hits <- 0
  tick <- function() hits <<- hits + 1
  res <- iq_decompose(x, rep(c("Low {<20k}", "{tick()}"), 20))
  out <- printed(res)
  expect_match(out, "Low {<20k}: n=20", fixed = TRUE)
  expect_match(out, "{tick()}: n=20", fixed = TRUE)
  expect_equal(hits, 0)
})

test_that("messages name only arguments the function has", {
  expect_error(iq_poverty(c(-1, 5), 3), "non-negative")
  for (call in list(quote(iq_poverty(c(-1, 5), 3)), quote(iq_lorenz(c(-1, 5))))) {
    msg <- tryCatch(eval(call), error = conditionMessage)
    expect_no_match(msg, "keep")
  }
  expect_error(iq_gini(c(-1, 5)), "keep")
})

test_that("rows with zero weight change nothing, and all-zero weights stop clearly", {
  x <- c(5, 1, 9, 14, 3)
  zeros <- c(x, 2, 500)
  w <- c(rep(1, 5), 0, 0)
  expect_no_warning(p <- iq_palma(zeros, w)$palma)
  expect_equal(p, iq_palma(x)$palma)
  expect_no_warning(v <- iq_polarisation(zeros, w)$wolfson)
  expect_equal(v, iq_polarisation(x)$wolfson)
  expect_equal(iq_poverty(c(1, 10, 20), 5, weights = c(0, 1, 1))$sen, 0)
  d <- iq_decompose(c(1, 2, 3, 4), c("a", "a", "b", "c"), weights = c(1, 1, 1, 0))
  expect_equal(d$total, iq_theil(c(1, 2, 3))$value)
  expect_equal(d$between + d$within, d$total)
  expect_error(iq_gini(x, rep(0, 5)), "above zero")
})

test_that("the Lorenz curve starts from the origin inside every index", {
  # Eight people on 1 and two on 6: the poorest four hold 4 of a total of 20
  expect_equal(iq_palma(c(1, 6), c(8, 2))$bottom40_share, 4 / 20)
  expect_equal(iq_shares(c(1, 6), c(8, 2), breaks = c(0.4, 1))$shares$income_share, c(4, 16) / 20)
})

test_that("the asymptotic interval leaves out each row exactly, from one sort", {
  one_by_one <- function(x, w, normalised) {
    vapply(seq_along(x), function(i) {
      .gini_weighted(x[-i], w[-i] / sum(w[-i]), normalised = normalised)
    }, numeric(1))
  }
  # Ties, uneven weights and negative values
  x <- c(5, 1, 1, 8, 13, 5, -2, 40, 5, 0)
  w <- c(1, 2, 1, 4, 1, 3, 2, 1, 1, 2) / 18
  for (normalised in c(FALSE, TRUE)) {
    expect_equal(sort(.gini_leave_one_out(x, w, normalised)),
                 sort(one_by_one(x, w, normalised)), tolerance = 1e-12)
  }
  # The Gini is undefined once the only positive income is left out
  expect_equal(.gini_leave_one_out(c(0, 0, 3), rep(1 / 3, 3)), c(0.5, 0.5, NA))

  jack <- one_by_one(x[x > 0], w[x > 0] / sum(w[x > 0]), FALSE)
  n <- length(jack)
  expect_equal(
    iq_gini(x[x > 0], w[x > 0], ci = TRUE, method = "asymptotic")$se,
    sqrt((n - 1) / n * sum((jack - mean(jack))^2))
  )
})
