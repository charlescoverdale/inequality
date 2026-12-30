# Confidence intervals. The help page is at the end of this file.

.check_ci <- function(ci, R, level, call = caller_env()) {
  .check_flag(ci, "ci", call = call)
  if (!ci) return(invisible())
  .check_number(R, "R", function(v) v >= 100 && v == round(v),
                "a whole number of 100 or more", call = call)
  .check_number(level, "level", function(v) v > 0 && v < 1,
                "between 0 and 1, for example 0.95", call = call)
  # Each end of the interval needs at least one bootstrap sample beyond it
  least <- ceiling(2 / (1 - level) - 1e-6) - 1
  if (R < least) {
    cli_abort("{.arg R} must be {least} or more for {.code level = {level}}.", call = call)
  }
}

# Warn when a sample is too small for a measure's interval. `needs` is the number
# of people from which, in paper/coverage.R, the interval held the true value about
# 90% of the time or more: 30 for some measures, and 200 for the rest and for any
# that were not tested. Theil T with a heavy tail needs more still, as the help
# says. Uneven weights make a sample worth less than its number of rows, so count
# equally weighted people. `needs` has names if there are several.
#
# With `top`, warn as well when the highest incomes have the largest weights, as in
# surveys that rich people are less likely to answer. Most of the uncertainty is at
# the top, and few rows then stand for it. `thin` is how many times fewer people the
# richest tenth rests on than a tenth of the sample. The limit was found by trial in
# simulations: with up to a few hundred people it catches most samples of the kinds in
# which the interval for the Gini held the true value less than about 88% of the
# time. It has no theory behind it, and no rule can see that a sample holds no rich
# people at all.
.warn_few <- function(s, needs, top = TRUE, call = caller_env()) {
  worth <- 1 / sum(s$v) + 1e-6
  short <- needs[worth < needs]
  rich <- .people_in(s, 0.9, 1)
  thin <- worth / 10 / rich
  problem <- c(
    if (length(short)) {
      if (length(needs) == 1L) {
        "This interval may be too narrow: it needs about {needs} people, and these data are worth {floor(worth)}."
      } else {
        "These data are worth {floor(worth)} people, so some intervals may be too narrow: {names(short)}."
      }
    },
    if (top && thin > 1.2 && worth < 50 * thin^3) {
      "The highest incomes have large weights, so {if (length(needs) == 1L) 'this interval' else 'most of these intervals'} may be too narrow: the richest tenth rests on about {signif(rich, 2)} people."
    }
  )
  if (!length(problem)) return(invisible())
  names(problem) <- c("", "!")[seq_along(problem)]
  cli_warn(c(problem, "i" = "See {.code ?iq_intervals}."), call = call)
}

# Draw people with equal probability, let them keep their weights, and apply
# `f`. Rows stay in order of income, so a draw only counts how often each row
# came up. Drawing in proportion to the weights would leave out the variation
# that the weights add.
.bootstrap <- function(d, f, R) {
  n <- length(d$x)
  draws <- lapply(seq_len(R), function(i) {
    f(.sample(d$x, d$w, tabulate(sample.int(n, n, replace = TRUE), n)))
  })
  matrix(unlist(draws), ncol = R)
}

# Studentised bootstrap for one or more measures, and percentile bootstrap for
# `plain` ones, all from the same draws. `most` is the highest value a measure
# can take; the lowest is `least`. `needs` and `top` are for .warn_few().
.intervals <- function(d, measures, R, level, least = 0, most = 1, plain = list(),
                       needs = 30, top = length(measures) > 0, call = caller_env()) {
  estimate <- function(s) {
    vapply(measures, function(f) {
      m <- f(s)
      c(m$value, .se(s, m$terms))
    }, numeric(2))
  }
  full <- .sample(d$x, d$w)
  k <- length(measures)
  now <- if (k) estimate(full) else matrix(numeric(0), 2L)
  value <- now[1L, ]
  se <- now[2L, ]
  defined <- !is.na(c(value, vapply(plain, function(f) f(full), numeric(1))))
  out <- data.frame(se = rep(NA_real_, length(defined)), lower = NA_real_, upper = NA_real_)
  if (!any(defined)) return(out)
  .warn_few(full, if (length(needs) > 1L) needs[defined] else needs, top, call = call)

  draws <- .bootstrap(d, function(s) {
    b <- if (k) estimate(s) else matrix(numeric(0), 2L)
    c(ifelse(b[2L, ] > 0, (b[1L, ] - value) / b[2L, ], NA_real_),
      vapply(plain, function(f) f(s), numeric(1)))
  }, R)

  # A draw has no answer if, for example, it holds no poor people. A few such
  # draws are left out. Many mean that the data cannot support an interval.
  lost <- rowMeans(!is.finite(draws))
  flat <- c(se == 0, rep(FALSE, length(plain))) & defined
  usable <- defined & !flat & lost <= 0.1
  least <- rep_len(least, k)
  most <- rep_len(most, k)
  for (j in which(usable)) {
    z <- draws[j, is.finite(draws[j, ])]
    # Type 6 puts the limits at the ranks Davidson uses, such as 25 and 975 of 999
    q <- quantile(z, c(1 - level, 1 + level) / 2, names = FALSE, type = 6)
    out[j, ] <- if (j <= k) {
      c(se[j], max(value[j] - q[2L] * se[j], least[j]), min(value[j] - q[1L] * se[j], most[j]))
    } else {
      c(sd(z), q)
    }
  }

  if (any(flat)) {
    cli_warn("No interval: everyone counts the same in this measure, so the data do not show how uncertain it is.", call = call)
  }
  many <- defined & !flat & !usable
  if (any(many)) {
    cli_warn("No interval: too few different incomes decide the result. {round(100 * max(lost[many]))}% of the bootstrap samples had no answer.", call = call)
  }
  some <- usable & lost > 0.01
  if (any(some)) {
    cli_warn("Few different incomes decide this result, so take its interval as rough. {round(100 * max(lost[some]))}% of the bootstrap samples had no answer and were left out.", call = call)
  }
  out
}

# Wilson (1927) score interval for a proportion. With weights, the number of
# people is the number that would give the same variance with equal weights.
.wilson <- function(s, value, se, level) {
  n <- if (se > 0) value * (1 - value) / se^2 else 1 / sum(s$v)
  z <- qnorm((1 + level) / 2)
  middle <- value + z^2 / (2 * n)
  half <- z * sqrt(value * (1 - value) / n + z^2 / (4 * n^2))
  ends <- pmin(pmax(c(middle - half, middle + half) / (1 + z^2 / n), 0), 1)
  # Exact when nobody or everybody is poor. Rounding can miss it by a hair
  if (value == 0) ends[1] <- 0
  if (value == 1) ends[2] <- 1
  ends
}

# The interval fields shared by functions that return a single measure
.ci_fields <- function(ci, d, measure, R, level, least = 0, most = 1,
                       plain = list(), needs = 30, call = caller_env()) {
  if (!ci) return(list(se = NULL, ci_lower = NULL, ci_upper = NULL, level = NULL))
  i <- .intervals(d, measure, R, level, least, most, plain, needs, call = call)
  list(se = i$se, ci_lower = i$lower, ci_upper = i$upper, level = level)
}

.show_interval <- function(lower, upper, digits = 4) {
  if (is.na(lower)) return("no interval")
  show <- function(v) format(round(v, digits), scientific = FALSE, trim = TRUE)
  paste0("[", show(lower), ", ", show(upper), "]")
}

.print_interval <- function(x, digits = 4) {
  if (is.null(x$level)) return(invisible())
  interval <- .show_interval(x$ci_lower, x$ci_upper, digits)
  if (is.na(x$ci_lower)) interval <- "not available"
  cli_bullets(c("*" = "{100 * x$level}% interval: {interval}"))
}

#' Confidence intervals: method and tests
#'
#' What `ci = TRUE` does, and how often the intervals held the true value in
#' simulations.
#'
#' @section Method:
#' Most intervals are studentised bootstrap intervals, the method Davidson (2009)
#' recommends for the Gini. The function draws `R` new samples from your data. In
#' each it works out how many standard errors the measure is away from the value
#' in your data. The spread of those numbers replaces the 1.96 of a textbook
#' interval, so the interval can be longer on one side, as it should be when a few
#' incomes are very high.
#'
#' The standard errors come from each person's influence on the measure. For the
#' Gini without weights that is Davidson's equation 19, and the interval is built
#' around the corrected Gini. For the other measures it is the same step with their own
#' formulas. Davidson and Flachaire (2007) tested this bootstrap for the Theil index
#' and for poverty severity. For poverty it worked well. For Theil it did better than
#' the other standard methods, but was still not accurate when the top incomes had a
#' heavy tail, even in very large samples. A bootstrap with a model of the top of the
#' distribution did better there. This package does not have that one.
#'
#' There are two exceptions. Percentile ratios use the plain percentile bootstrap.
#' The poverty headcount uses Wilson's interval for a proportion, and needs no
#' bootstrap.
#'
#' The bootstrap is random. Call [set.seed()] first if you need the same limits
#' again.
#'
#' @section Weights:
#' Weights are treated as survey weights: people are drawn with equal chances and
#' keep their weights. The intervals do not allow for clusters or strata, so they
#' are usually too narrow for surveys that have them. The \CRANpkg{convey} package
#' does that.
#'
#' With weights, the correction to the Gini leaves out the pairs in which a person
#' is compared with themselves. It divides the Gini by 1 - S, where S is the sum of
#' p^2 x / m over all rows, p is a row's share of the total weight, x its income and m
#' the mean income. With equal weights that is Davidson's n / (n - 1). The influence of a
#' row is then how fast the corrected Gini changes with its weight, the usual way to get
#' the variance of a weighted Gini (Langel and Tille, 2013). The correction for unequal
#' weights is this package's own, and so is the use of weights in the bootstrap. The
#' tables below test them.
#'
#' In a small sample the standard error of the Gini is therefore a little larger with
#' weights that are almost equal than with none: by 8 to 10 per cent on average with 30
#' people, 2 with 200 and less than 1 with 1,000. With ten people and one very high
#' income it can be several times larger, or far smaller.
#'
#' @eval readLines("paper/tables/coverage-help.txt")
#'
#' @references
#' Davidson, R. (2009). "Reliable inference for the Gini index." *Journal of
#' Econometrics*, 150(1), 30-40. \doi{10.1016/j.jeconom.2008.11.004}
#'
#' Davidson, R. and Flachaire, E. (2007). "Asymptotic and bootstrap inference for
#' inequality and poverty measures." *Journal of Econometrics*, 141(1), 141-166.
#' \doi{10.1016/j.jeconom.2007.01.009}
#'
#' Langel, M. and Tille, Y. (2013). "Variance estimation of the Gini index:
#' revisiting a result several times published." *Journal of the Royal Statistical
#' Society: Series A*, 176(2), 521-540. \doi{10.1111/j.1467-985X.2012.01048.x}
#'
#' @name iq_intervals
#' @aliases iq_intervals
NULL
