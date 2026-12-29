# The indices against their definitions, worked out another way

x <- c(3, 8, 8, 12, 20, 31, 50)
w <- c(2, 1, 3, 1, 4, 2, 1)
rows <- rep(x, w)

test_that("the Gini is half the mean gap between all pairs, over the mean", {
  gap <- function(v) mean(abs(outer(v, v, "-"))) / (2 * mean(v))
  expect_equal(iq_gini(x)$gini, gap(x))
  expect_equal(iq_gini(x, weights = w)$gini, gap(rows))
  # Leaving out each person's gap with themselves gives the corrected Gini
  pairs <- outer(rows, rows, "-")
  expect_equal(iq_gini(rows)$gini_corrected,
               sum(abs(pairs)) / (14 * 13) / (2 * mean(rows)))
  expect_equal(iq_gini(c(0, 0, 0, 1))$gini, 0.75)
  expect_equal(iq_gini(c(0, 0, 0, 1))$gini_corrected, 1)
})

test_that("the Gini formula also holds with negative values", {
  v <- c(-5, -1, 0, 5, 20, 80)
  expect_equal(iq_gini(v, negatives = "keep")$gini,
               mean(abs(outer(v, v, "-"))) / (2 * mean(v)))
})

test_that("generalised entropy indices match their formulas", {
  r <- rows / mean(rows)
  expect_equal(iq_theil(x, w)$value, mean(r * log(r)))
  expect_equal(iq_theil(x, w, index = "L")$value, -mean(log(r)))
  # GE(2) is half the squared coefficient of variation
  expect_equal(iq_theil(x, w, index = 2)$value, mean((r - 1)^2) / 2)
  expect_equal(iq_theil(x, w, index = 0.5)$value, mean(sqrt(r) - 1) / -0.25)
})

test_that("the Atkinson index matches its formula", {
  # Epsilon 1 uses the geometric mean, 2 the harmonic mean
  expect_equal(iq_atkinson(x, w, epsilon = 1)$value, 1 - exp(mean(log(rows))) / mean(rows))
  expect_equal(iq_atkinson(x, w, epsilon = 2)$value, 1 - 1 / mean(1 / rows) / mean(rows))
  a <- iq_atkinson(x, w, epsilon = 0.5)
  expect_equal(a$value, 1 - mean(sqrt(rows))^2 / mean(rows))
  expect_equal(a$ede, mean(sqrt(rows))^2)
  # Close to the lowest income over the mean when epsilon is very high
  expect_equal(iq_atkinson(x * 1e4, epsilon = 1e4)$value, 1 - 3 / mean(x), tolerance = 1e-3)
})

test_that("large samples come close to the known values for a lognormal", {
  x <- qlnorm(ppoints(1e5), 10, 0.8)
  expect_equal(iq_gini(x)$gini, 2 * pnorm(0.8 / sqrt(2)) - 1, tolerance = 1e-3)
  expect_equal(iq_theil(x)$value, 0.32, tolerance = 1e-3)
  expect_equal(iq_theil(x, index = "L")$value, 0.32, tolerance = 1e-3)
  expect_equal(iq_atkinson(x)$value, 1 - exp(-0.16), tolerance = 1e-3)
  expect_equal(iq_palma(x)$palma,
               pnorm(0.8 - qnorm(0.9)) / pnorm(qnorm(0.4) - 0.8), tolerance = 1e-3)
  expect_equal(iq_percentile_ratio(x)$ratio, exp(1.6 * qnorm(0.9)), tolerance = 1e-3)
})

test_that("zeros count where the index allows them", {
  z <- c(0, 1, 2, 3)
  r <- z / 1.5
  expect_equal(iq_theil(z)$value, sum(r[-1] * log(r[-1])) / 4)
  expect_equal(iq_theil(z, index = 2)$value, mean((r - 1)^2) / 2)
  expect_equal(iq_atkinson(z)$value, 1 - mean(sqrt(z))^2 / 1.5)
  expect_error(iq_theil(z, index = "L"), "above zero")
  expect_error(iq_atkinson(z, epsilon = 1), "above zero")
})

test_that("an index that is undefined is NA with a warning", {
  expect_warning(g <- iq_gini(c(-5, 1, 2), negatives = "keep"), "undefined")
  expect_identical(g$gini, NA_real_)
  expect_warning(g <- iq_gini(c(0, 0)), "undefined")
  expect_warning(v <- iq_theil(c(0, 0)), "undefined")
  expect_warning(a <- iq_atkinson(c(0, 0)), "undefined")
  expect_identical(c(g$gini, v$value, a$value), rep(NA_real_, 3))
})

test_that("iq_compare() gives the same values as the functions, and Hoover", {
  t <- iq_compare(x, w)$table
  value <- setNames(t$value, t$measure)
  expect_equal(value[["Gini"]], iq_gini(x, w)$gini)
  expect_equal(value[["Theil T (GE1)"]], iq_theil(x, w)$value)
  expect_equal(value[["Theil L (GE0)"]], iq_theil(x, w, "L")$value)
  expect_equal(value[["Atkinson (e=0.5)"]], iq_atkinson(x, w)$value)
  expect_equal(value[["Atkinson (e=1.0)"]], iq_atkinson(x, w, 1)$value)
  expect_equal(value[["Palma ratio"]], iq_palma(x, w)$palma)
  expect_equal(value[["P90/P10"]], iq_percentile_ratio(x, w)$ratio)
  expect_equal(value[["P80/P20"]], iq_percentile_ratio(x, w, 80, 20)$ratio)
  # Half the average gap to the mean, over the mean
  expect_equal(value[["Hoover"]], mean(abs(rows - mean(rows))) / (2 * mean(rows)))
})

test_that("iq_compare() names the rows it cannot give", {
  expect_warning(t <- iq_compare(c(0, x))$table, "Theil L.*Atkinson \\(e=1.0\\)")
  # The zero is also the P10 of these eight people
  expect_identical(t$measure[is.na(t$value)], c("Theil L (GE0)", "Atkinson (e=1.0)", "P90/P10"))
  # A negative P10 used to give a P90/P10 of -200
  debts <- c(-5000, 0, 5000, 20000, 80000, 250000, 1e6)
  t <- suppressWarnings(iq_compare(debts, negatives = "keep"))$table
  expect_identical(t$measure[!is.na(t$value)], c("Gini", "Hoover"))
})

test_that("rounding cannot take an index below zero", {
  same <- rep(0.1, 7)
  for (w in list(NULL, c(0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7))) {
    values <- c(iq_gini(same, w)$gini, iq_theil(same, w)$value,
                iq_theil(same, w, index = "L")$value, iq_theil(same, w, index = 2)$value,
                iq_atkinson(same, w)$value, iq_atkinson(same, w, epsilon = 2)$value)
    expect_true(all(values >= 0 & values < 1e-12))
  }
})

test_that("an index too large to store stops", {
  y <- c(rep(1, 999), 1e9)
  expect_error(iq_theil(y, index = 400), "too high")
  expect_error(iq_decompose(y, y > 1, index = 400), "too high")
})
