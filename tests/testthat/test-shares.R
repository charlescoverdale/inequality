# Shares, ratios and the Lorenz curve

x <- c(10, 20, 30, 40, 100)

test_that("shares match sums by hand and add to 1", {
  s <- iq_shares(1:200)$shares
  expect_equal(s$income_share, c(sum(1:100), sum(101:180), sum(181:198), 199 + 200) / sum(1:200))
  expect_equal(s$segment, c("Bottom 50%", "P50-P90", "P90-P99", "Top 1%"))
  # The third of five people is split between two halves
  expect_equal(iq_shares(x, breaks = c(0.5, 1))$shares$income_share, c(45, 155) / 200)
  # Rounding used to leave out the richest person at sizes such as these
  total <- vapply(c(29, 57, 100, 113), function(n) {
    sum(suppressWarnings(iq_shares(exp(seq_len(n) / 9)))$shares$income_share)
  }, numeric(1))
  expect_equal(total, rep(1, 4))
})

test_that("segments are named as finely as the breaks", {
  s <- iq_shares(1:5000, breaks = c(0.99, 0.999, 1))$shares
  expect_equal(s$segment, c("Bottom 99%", "P99-P99.9", "Top 0.1%"))
})

test_that("the Palma ratio is the top tenth over the bottom four", {
  expect_equal(iq_palma(1:10)$palma, 10 / (1 + 2 + 3 + 4))
  expect_equal(iq_palma(rep(5, 10))$palma, 0.25)
  expect_warning(p <- iq_palma(c(0, 0, 0, 0, 1)), "undefined")
  expect_identical(p$palma, NA_real_)
})

test_that("percentiles are type 2 of quantile(), and weights are repeated rows", {
  v <- c(3, 8, 8, 12, 20, 31, 50)
  w <- c(2, 1, 3, 1, 4, 2, 1)
  for (p in list(c(90, 10), c(80, 20), c(50, 10))) {
    r <- iq_percentile_ratio(v, w, upper = p[1], lower = p[2])
    q <- quantile(rep(v, w), p / 100, type = 2, names = FALSE)
    expect_equal(c(r$upper_value, r$lower_value, r$ratio), c(q, q[1] / q[2]))
  }
})

test_that("percentile ratios refuse shares and flag a base of zero or less", {
  expect_error(iq_percentile_ratio(x, upper = 0.9, lower = 0.1), "0 to 100")
  expect_error(iq_percentile_ratio(x, upper = 10, lower = 90), "above")
  for (v in list(c(0, 0, 0, 1, 2), c(-5, 1, 2, 3))) {
    expect_warning(r <- iq_percentile_ratio(v), "no meaning")
    expect_identical(r$ratio, NA_real_)
  }
})

test_that("the Lorenz curve matches running totals and the Gini", {
  l <- iq_lorenz(sample(x))
  expect_equal(l$curve$cum_pop, 0:5 / 5)
  expect_equal(l$curve$cum_income, c(0, 10, 30, 60, 100, 200) / 200)
  # Twice the area between the curve and the diagonal
  area <- sum(diff(l$curve$cum_pop) * (head(l$curve$cum_income, -1) + l$curve$cum_income[-1]) / 2)
  expect_equal(l$gini, 1 - 2 * area)
  expect_error(iq_lorenz(c(0, 0)), "zero")
  # Rounding error in the running totals must not carry the curve past 1
  end <- tail(iq_lorenz(exp((1:2000) / 300))$curve, 1)
  expect_identical(c(end$cum_pop, end$cum_income), c(1, 1))
})

test_that("plot() draws the curve and lets the title be changed", {
  file <- tempfile(fileext = ".pdf")
  grDevices::pdf(file)
  on.exit({
    grDevices::dev.off()
    unlink(file)
  })
  expect_no_warning(plot(iq_lorenz(x), main = "Incomes", xlab = "People"))
})

test_that("shares warn when a part is too small", {
  expect_warning(iq_shares(1:20), "less than one person")
  expect_warning(iq_shares(1:200, ci = TRUE, R = 100), "too narrow")
  expect_warning(s <- iq_shares(c(-10, 1, 2), breaks = c(0.5, 1), negatives = "keep"), "undefined")
  expect_identical(s$shares$income_share, c(NA_real_, NA_real_))
})

test_that("every thin part gets a warning, and uneven weights count as fewer people", {
  y <- 1:300
  few <- function(b, w = NULL) iq_shares(y, w, breaks = b, ci = TRUE, R = 100)
  expect_warning(few(c(0.02, 0.5, 1)), "Bottom 2%")
  expect_warning(few(c(0.5, 0.52, 1)), "P50-P52")
  expect_no_warning(few(c(0.5, 0.9, 1)))
  # 30 rows in the top part, but two of them carry nearly all its weight
  w <- rep(1, 300)
  w[295:296] <- 100
  expect_warning(expect_warning(few(c(0.5, 1 - 130 / sum(w), 1), w), "few people"), "200 people")
})

test_that("breaks from running totals are accepted", {
  # Added up one by one, ten tenths miss 1 on every computer. cumsum() keeps more
  # digits on some, and hits it.
  tenths <- Reduce(`+`, rep(0.1, 10), accumulate = TRUE)
  expect_false(tenths[10] == 1)
  expect_equal(iq_shares(1:100, breaks = tenths)$shares$income_share,
               iq_shares(1:100, breaks = 1:10 / 10)$shares$income_share)
  expect_error(iq_shares(1:100, breaks = c(0.5, 0.999)), "ending with 1")
})
