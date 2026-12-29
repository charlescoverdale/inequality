# Confidence intervals

set.seed(1)
x <- rlnorm(60, 10, 0.8)
w <- runif(60, 1, 5)

# Davidson (2009), typed from section 4 of the paper
davidson <- function(y) {
  y <- sort(y)
  n <- length(y)
  mu <- mean(y)
  w <- (2 * seq_len(n) - 1) * y / (2 * n)
  v <- cumsum(y) / n
  gini <- n * (2 * mean(w) / mu - 1) / (n - 1)
  z <- -(gini + 1) * y + 2 * (w - v)
  c(gini, sqrt(sum((z - mean(z))^2)) / (n * mu))
}

test_that("the Gini, its standard error and its interval are Davidson's", {
  full <- davidson(x)
  set.seed(2)
  g <- iq_gini(x, ci = TRUE, R = 199)
  expect_equal(c(g$gini_corrected, g$se), full)

  set.seed(2)
  y <- sort(x)
  t <- replicate(199, {
    b <- davidson(y[sample.int(60, 60, replace = TRUE)])
    (b[1] - full[1]) / b[2]
  })
  # The 5th and 195th of 199
  expect_equal(c(g$ci_lower, g$ci_upper), full[1] - sort(t)[c(195, 5)] * full[2])
})

test_that("standard errors agree with leaving out one person at a time", {
  close <- function(f, field = "se", value) {
    left_out <- vapply(1:60, function(i) value(f(x[-i], w[-i], ci = FALSE)), numeric(1))
    se <- suppressWarnings(f(x, w, ci = TRUE))[[field]]
    expect_equal(se, sqrt(59 / 60 * sum((left_out - mean(left_out))^2)), tolerance = 0.12)
  }
  close(function(...) iq_gini(..., R = 100), value = function(r) r$gini_corrected)
  close(function(...) iq_theil(..., R = 100), value = function(r) r$value)
  close(function(...) iq_theil(..., index = "L", R = 100), value = function(r) r$value)
  close(function(...) iq_atkinson(..., R = 100), value = function(r) r$value)
  close(function(...) iq_atkinson(..., epsilon = 2, R = 100), value = function(r) r$value)
  close(function(...) iq_palma(..., R = 100), value = function(r) r$palma)
})

test_that("iq_compare() gives the same intervals as the functions", {
  limits <- function(r) c(r$ci_lower, r$ci_upper)
  same_draws <- function(f, ...) {
    set.seed(3)
    suppressWarnings(f(x, w, ..., ci = TRUE, R = 100))
  }
  t <- same_draws(iq_compare)$table
  row <- function(name) as.numeric(t[t$measure == name, c("ci_lower", "ci_upper")])
  expect_equal(row("Gini"), limits(same_draws(iq_gini)))
  expect_equal(row("Theil T (GE1)"), limits(same_draws(iq_theil)))
  expect_equal(row("Atkinson (e=1.0)"), limits(same_draws(iq_atkinson, epsilon = 1)))
  expect_equal(row("Palma ratio"), limits(same_draws(iq_palma)))
  expect_equal(row("P90/P10"), limits(same_draws(iq_percentile_ratio)))
})

test_that("a 95% interval for the Gini holds the true value about that often", {
  # 91.9% in 1,000 samples of this kind; the percentile bootstrap held it 82.9%
  truth <- 2 * pnorm(0.8 / sqrt(2)) - 1
  set.seed(4)
  held <- replicate(200, {
    g <- iq_gini(rlnorm(50, 10, 0.8), ci = TRUE, R = 199)
    g$ci_lower <= truth && truth <= g$ci_upper
  })
  expect_gt(mean(held), 0.88)
})

test_that("multiplying incomes or weights changes nothing", {
  go <- function(...) {
    set.seed(5)
    suppressWarnings(iq_compare(..., ci = TRUE, R = 100))$table
  }
  expect_equal(go(x * 1000, w), go(x, w))
  expect_equal(go(x, w * 1000), go(x, w))
})

test_that("an undefined value has no interval beside it", {
  # Bootstrap samples that miss the zero do have a Theil L
  t <- suppressWarnings(iq_compare(c(0, x), ci = TRUE, R = 100))$table
  expect_identical(is.na(t$ci_lower), is.na(t$value))
  expect_identical(is.na(t$ci_upper), is.na(t$value))
  g <- suppressWarnings(iq_gini(c(-1e7, x), negatives = "keep", ci = TRUE, R = 100))
  expect_identical(c(g$gini, g$ci_lower, g$ci_upper), rep(NA_real_, 3))
})

test_that("data that cannot support an interval say so", {
  expect_warning(iq_gini(x[1:20], ci = TRUE, R = 100), "30 people")
  # 60 rows, but one of them carries nearly all the weight
  expect_warning(iq_gini(x, c(1e4, rep(1, 59)), ci = TRUE, R = 100), "30 people")
  # Theil T needs more people than the Gini
  expect_warning(iq_theil(x, ci = TRUE, R = 100), "200 people")
  expect_warning(iq_poverty(x, line = sort(x)[6], ci = TRUE, R = 100), "Only 5 people")
  expect_warning(g <- iq_gini(rep(5, 50), ci = TRUE, R = 100), "No interval")
  expect_identical(g$ci_lower, NA_real_)
  expect_warning(g <- iq_gini(c(rep(0, 39), 1), ci = TRUE, R = 100), "No interval")
  expect_identical(g$ci_upper, NA_real_)
})

test_that("the corrected Gini leaves out pairs of one person with themselves", {
  gap <- abs(outer(x, x, "-"))
  total <- outer(x, x, "+")
  pairs <- outer(w, w)
  diag(pairs) <- 0
  g <- iq_gini(x, w)
  expect_equal(g$gini_corrected, sum(pairs * gap) / sum(pairs * total))
  # These came to 5 and 1.48 when the correction ignored who had the weight
  expect_equal(iq_gini(c(0, 1), c(9, 1))$gini_corrected, 1)
  expect_equal(iq_gini(c(0, 0, 0, 1), c(1, 1, 10, 1))$gini_corrected, 1)
  expect_warning(g <- iq_gini(c(-2, 1), c(1, 3), negatives = "keep", ci = TRUE, R = 100),
                 "No interval")
  expect_identical(g$ci_lower, NA_real_)
})

test_that("intervals warn when the highest incomes have the largest weights", {
  y <- sort(rlnorm(200, 10, 0.8))
  steep <- 1 + y / median(y)
  expect_warning(iq_gini(y, steep, ci = TRUE, R = 100), "highest incomes have large weights")
  expect_warning(iq_theil(y, steep, index = "L", ci = TRUE, R = 100), "highest incomes")
  expect_warning(iq_compare(y, steep, ci = TRUE, R = 100), "highest incomes")
  # The same weights on the lowest incomes do no harm, nor do they to a percentile
  expect_no_warning(iq_gini(y, rev(steep), ci = TRUE, R = 100))
  expect_no_warning(iq_gini(y, ci = TRUE, R = 100))
  expect_no_warning(iq_percentile_ratio(y, steep, ci = TRUE, R = 100))
})

test_that("the interval of a percentile ratio warns when few people are beyond it", {
  y <- rlnorm(200, 10, 0.8)
  expect_warning(iq_percentile_ratio(y, upper = 99, lower = 50, ci = TRUE, R = 100),
                 "2 people above P99")
  expect_warning(iq_percentile_ratio(y, upper = 50, lower = 1, ci = TRUE, R = 100),
                 "2 people below P1")
  expect_no_warning(iq_percentile_ratio(y, upper = 98, lower = 2, ci = TRUE, R = 100))
  # A 99% interval needs more
  expect_warning(iq_percentile_ratio(y, upper = 98, ci = TRUE, R = 199, level = 0.99),
                 "needs about 5")
  # Two rows with most of the weight of the top tenth
  uneven <- rep(1, 200)
  uneven[rank(-y) %in% 5:6] <- 50
  expect_warning(expect_warning(iq_percentile_ratio(y, uneven, ci = TRUE, R = 100), "above P90"),
                 "30 people")
})

test_that("the Atkinson interval warns above an epsilon of 2", {
  y <- qlnorm(ppoints(300), 10, 0.8)
  expect_no_warning(iq_atkinson(y, epsilon = 2, ci = TRUE, R = 100))
  expect_warning(iq_atkinson(y, epsilon = 2.5, ci = TRUE, R = 100), "above 2.*far too narrow")
})

test_that("the Atkinson interval warns up to 2 when very low incomes are common", {
  # Dagum incomes. The share with less than x goes as x^k near zero, and the
  # standard error needs k > 2 * epsilon - 2
  dagum <- function(n, k) (ppoints(n)^(-3.5 / k) - 1)^(-1 / 3.5)
  y <- dagum(1000, 1.2)
  tail <- function(y, w = rep(1, length(y))) .lower_tail(.sample(sort(y), w[order(y)]))
  expect_equal(tail(y), 1.2, tolerance = 0.05)
  expect_equal(tail(dagum(1000, 2)), 2, tolerance = 0.05)
  expect_warning(iq_atkinson(y, epsilon = 2, ci = TRUE, R = 100), "Very low incomes are common")
  expect_warning(iq_atkinson(y, epsilon = 1.75, ci = TRUE, R = 100), "epsilon = 1.75")
  expect_no_warning(iq_atkinson(y, epsilon = 1.5, ci = TRUE, R = 100))
  expect_no_warning(iq_atkinson(y, epsilon = 1, ci = TRUE, R = 100))
  expect_no_warning(iq_atkinson(c(0, 0, y), epsilon = 0.5, ci = TRUE, R = 100))
  # No warning about an interval that was not asked for
  expect_no_warning(iq_atkinson(y, epsilon = 2))
  # A weight of 2 is the same as the row twice, and a common lowest income is no tail
  twice <- rep(1:2, length.out = 1000)
  expect_equal(tail(y, twice), tail(rep(y, twice)), tolerance = 0.01)
  expect_identical(tail(pmax(y, sort(y)[200])), Inf)
})

test_that("iq_compare() warns about percentile ratios as iq_percentile_ratio() does", {
  y <- rlnorm(200, 10, 0.8)
  # One row has most of the weight of the richest tenth
  uneven <- rep(1, 200)
  uneven[which.max(y)] <- 20
  one <- capture_warnings(iq_percentile_ratio(y, uneven, ci = TRUE, R = 100))
  all <- capture_warnings(iq_compare(y, uneven, ci = TRUE, R = 100))
  expect_match(one, "too narrow.*above P90", all = FALSE)
  expect_match(all, "The interval for P90/P10 is too narrow.*above P90", all = FALSE)
  # Nothing to say without an interval
  expect_no_warning(iq_compare(y, uneven))
})

test_that("iq_compare() says which Gini its interval belongs to", {
  set.seed(6)
  r <- suppressWarnings(iq_compare(x, w, ci = TRUE, R = 100))
  expect_equal(r$gini_corrected, iq_gini(x, w)$gini_corrected)
  expect_message(print(r), "corrected for sample size")
  expect_null(iq_compare(x, w)$gini_corrected)
})
