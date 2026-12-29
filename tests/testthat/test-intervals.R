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
