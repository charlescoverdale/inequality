
test_that("the standard error of a weighted Gini follows its change with each weight", {
  # Between everyone and everyone else, straight from the definition
  corrected <- function(x, p) {
    pairs <- outer(p, p)
    diag(pairs) <- 0
    sum(pairs * abs(outer(x, x, "-"))) / sum(pairs * outer(x, x, "+"))
  }
  set.seed(7)
  x <- c(rlnorm(39), 40)
  for (w in list(runif(40, 1, 9), c(rep(1, 39), 6))) {
    # Rows drawn with equal chances, so each counts in proportion to its weight
    slope <- vapply(seq_along(x), function(i) {
      h <- 1e-6 * w[i]
      up <- down <- w
      up[i] <- w[i] + h
      down[i] <- w[i] - h
      (corrected(x, up) - corrected(x, down)) / (2 * h) * w[i]
    }, numeric(1))
    r <- suppressWarnings(iq_gini(x, weights = w, ci = TRUE, R = 100))
    expect_equal(r$gini_corrected, corrected(x, w))
    expect_equal(r$se, sqrt(sum((slope - mean(slope))^2)), tolerance = 1e-5)
  }
})
