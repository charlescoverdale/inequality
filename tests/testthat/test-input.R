# Input that a real file or a slip of the keyboard produces

x <- c(1, 2, 3, 4, 10)
every <- list(
  iq_gini = iq_gini, iq_theil = iq_theil, iq_atkinson = iq_atkinson,
  iq_shares = function(x, ...) iq_shares(x, breaks = c(0.5, 1), ...),
  iq_palma = iq_palma, iq_percentile_ratio = iq_percentile_ratio,
  iq_lorenz = iq_lorenz, iq_compare = iq_compare,
  iq_poverty = function(x, ...) iq_poverty(x, line = 3, ...),
  iq_decompose = function(x, ...) iq_decompose(x, rep_len(c("a", "b"), length(x)), ...)
)
with_ci <- every[setdiff(names(every), c("iq_lorenz", "iq_decompose"))]

test_that("every function stops at bad incomes and weights, and names them", {
  for (f in every) {
    expect_error(f(c("1", "2")), "`x`.*numeric")
    expect_error(f(factor(1:3)), "`x`.*numeric")
    expect_error(f(NULL), "`x`.*numeric")
    expect_error(f(5), "at least 2")
    expect_error(f(c(1, 2, Inf)), "`x`.*infinite")
    expect_error(f(c(1, NA, 3)), "`x`.*NA")
    expect_error(f(x, weights = 1:3), "`weights`.*same length")
    expect_error(f(x, weights = c(1, 1, 1, 1, NA)), "`weights`.*NA")
    expect_error(f(x, weights = c(1, 1, 1, 1, -1)), "`weights`.*negative")
    expect_error(f(x, weights = letters[1:5]), "`weights`.*numeric")
    expect_error(f(x, weights = c(0, 0, 0, 0, 1)), "at least 2")
    expect_error(f(x, na.rm = NA), "`na.rm`")
  }
})

test_that("missing values and zero weights drop the whole row", {
  messy <- c(NA, x, 99, 1e6)
  weights <- c(1, 1, 2, 1, 3, 1, NA, 0)
  for (f in every[names(every) != "iq_decompose"]) {
    expect_equal(unclass(f(messy, weights = weights, na.rm = TRUE)),
                 unclass(f(x, weights = c(1, 2, 1, 3, 1))),
                 ignore_attr = TRUE)
  }
})

test_that("negative incomes stop unless asked for", {
  for (f in every[names(every) != "iq_percentile_ratio"]) {
    expect_error(f(c(-1, x)), "negative")
  }
  expect_error(iq_gini(x, negatives = "drop"), "`negatives`")
  # The advice is about negative values, not about zeros
  expect_error(iq_theil(c(-1, x)), "iq_gini.*keep")
  expect_error(iq_atkinson(c(-1, x)), "iq_gini.*keep")
  expect_error(iq_theil(c(0, x), index = "L"), "accept zeros")
})

test_that("settings for the interval are checked", {
  for (f in with_ci) {
    expect_error(f(x, ci = NA), "`ci`")
    expect_error(f(x, ci = TRUE, R = 5), "`R`")
    expect_error(f(x, ci = TRUE, R = 150.5), "`R`")
    expect_error(f(x, ci = TRUE, level = 95), "`level`")
    expect_error(f(x, ci = TRUE, R = 150, level = 0.99), "199 or more")
  }
})

test_that("each function's own settings are checked", {
  for (bad in list("X", NA, -1, c(0, 1), NULL)) {
    expect_error(iq_theil(x, index = bad), "`index`")
    expect_error(iq_decompose(x, c(1, 1, 2, 2, 2), index = bad), "`index`")
  }
  for (bad in list("1", NA, 0, -1, c(1, 2))) expect_error(iq_atkinson(x, epsilon = bad), "`epsilon`")
  for (bad in list(1, c(0.5, 0.5, 1), c(0.5, NA, 1), c(0, 1), c(0.5, 0.9), "half")) {
    expect_error(iq_shares(x, breaks = bad), "`breaks`")
  }
  expect_error(iq_percentile_ratio(x, upper = 900), "`upper`")
  expect_error(iq_percentile_ratio(x, lower = "10"), "`lower`")
  expect_error(iq_sample_data("panel"), "`type`")
})

test_that("order does not matter, and whole number columns work", {
  set.seed(1)
  v <- c(5L, 5L, 12L, 30L, 7L, 41L, 5L, 18L)
  w <- c(1, 4, 2, 2, 3, 1, 2, 5)
  o <- sample(8)
  expect_equal(iq_compare(v[o], w[o])$table, iq_compare(as.numeric(v), w)$table)
})

test_that("whole number weights can add up to more than 2.1 billion", {
  heavy <- rep(1000000000L, 5)
  expect_equal(iq_gini(x, weights = heavy)$gini, iq_gini(x)$gini)
  expect_equal(iq_decompose(x, c(1, 1, 2, 2, 2), weights = heavy)$within,
               iq_decompose(x, c(1, 1, 2, 2, 2))$within)
})

test_that("the sample data are the same every time and leave the seed alone", {
  set.seed(1)
  before <- .Random.seed
  d <- iq_sample_data()
  expect_identical(.Random.seed, before)
  expect_identical(iq_sample_data(), d)
  expect_equal(c(nrow(d), nrow(iq_sample_data("grouped"))), c(1000, 1000))
})
