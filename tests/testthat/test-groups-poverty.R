# Between and within groups, and poverty

x <- c(5, 9, 14, 20, 22, 60, 75)
g <- c("a", "a", "a", "b", "b", "b", "b")
w <- c(1, 2, 1, 3, 1, 1, 2)

test_that("the two parts follow the formulas and add to the total", {
  mu <- mean(x)
  m <- c(mean(x[1:3]), mean(x[4:7]))
  n <- c(3, 4) / 7
  t <- c(iq_theil(x[1:3])$value, iq_theil(x[4:7])$value)
  l <- c(iq_theil(x[1:3], index = "L")$value, iq_theil(x[4:7], index = "L")$value)

  d <- iq_decompose(x, g)
  expect_equal(d$between, sum(n * m / mu * log(m / mu)))
  expect_equal(d$within, sum(n * m / mu * t))
  expect_equal(d$groups$within_ge, t)
  d <- iq_decompose(x, g, index = "L")
  expect_equal(d$between, sum(n * log(mu / m)))
  expect_equal(d$within, sum(n * l))

  for (index in list("T", "L", 2, 0.5)) {
    d <- iq_decompose(x, g, w, index = index)
    expect_equal(d$between + d$within, d$total)
    expect_equal(d$total, iq_theil(x, w, index = index)$value)
    expect_equal(d$within, iq_decompose(rep(x, w), rep(g, w), index = index)$within)
  }
})

test_that("groups survive factors, missing values, zeros and odd names", {
  f <- factor(c(g, NA, "b"), levels = c("b", "a", "unused"))
  d <- iq_decompose(c(x, 1, NA), f, na.rm = TRUE)
  expect_equal(d$groups, iq_decompose(x, g)$groups)
  expect_error(iq_decompose(c(x, 1), c(g, NA)), "group.*NA")
  expect_error(iq_decompose(x, g[-1]), "group")

  # Everyone in one group has nothing
  d <- iq_decompose(c(0, 0, 1, 3), c("none", "none", "some", "some"))
  expect_equal(d$groups$within_ge[1], 0)
  expect_equal(d$between + d$within, iq_theil(c(0, 0, 1, 3))$value)
  # Braces in a name used to run as code
  expect_no_error(suppressMessages(print(iq_decompose(1:4, c("{stop()}", "{stop()}", "b", "b")))))
})

test_that("poverty measures match sums by hand", {
  # Shortfalls from a line of 20 are 3/4, 11/20 and 3/10; 20 itself is not poor
  p <- iq_poverty(x, line = 20)
  short <- c(15, 11, 6) / 20
  expect_equal(p$headcount, 3 / 7)
  expect_equal(p$gap, sum(short) / 7)
  expect_equal(p$severity, sum(short^2) / 7)
  expect_equal(p$n_poor, 3)
  p <- iq_poverty(x, line = 20, weights = w)
  expect_equal(p$gap, sum(short * c(1, 2, 1)) / 11)
})

test_that("the headcount interval is Wilson's", {
  # prop.test() without continuity correction gives the same interval
  p <- iq_poverty(1:40, line = 11, ci = TRUE, R = 100)$ci$headcount
  expect_equal(c(p$lower, p$upper),
               as.numeric(prop.test(10, 40, correct = FALSE)$conf.int))
})

test_that("nobody poor gives zeros, a headcount interval and a warning", {
  expect_warning(p <- iq_poverty(1:40 + 100, line = 50, ci = TRUE), "Nobody")
  expect_equal(c(p$headcount, p$gap, p$severity), c(0, 0, 0))
  # Rounding used to miss 0 and 1 by a hair, in ways that differ between computers
  for (n in c(1:40, 1000)) {
    ends <- .wilson(list(v = rep(1 / n, n)), 0, 0, 0.95)
    expect_identical(ends[1], 0)
    ends <- .wilson(list(v = rep(1 / n, n)), 1, 0, 0.95)
    expect_identical(ends[2], 1)
  }
  expect_equal(p$ci$headcount$lower, 0)
  expect_gt(p$ci$headcount$upper, 0)
  expect_identical(p$ci$gap$lower, NA_real_)
})

test_that("a poverty line that makes no sense stops", {
  for (line in list("20", NA, c(1, 2), 0, -5, Inf, NULL)) {
    expect_error(iq_poverty(x, line = line), "line")
  }
  expect_error(iq_poverty(x), "line")
})

test_that("poor people with uneven weights count as fewer", {
  y <- 1:200
  w <- rep(1, 200)
  w[1:2] <- 60
  expect_warning(expect_warning(iq_poverty(y, line = 20, weights = w, ci = TRUE, R = 100),
                                "worth 2.6"), "30 people")
  expect_no_warning(iq_poverty(y, line = 20, ci = TRUE, R = 100))
})
