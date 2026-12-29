#' Atkinson index
#'
#' Computes the Atkinson index: the share of total income that a society could
#' give up and be just as well off, if what is left were shared equally. It runs
#' from 0 (equality) to 1.
#'
#' `epsilon` says how much the society dislikes inequality. A higher value gives
#' more weight to people at the bottom. The choice is a value judgement, so it is
#' good practice to show results for more than one.
#'
#' Zeros are allowed when `epsilon` is below 1. From 1 upwards a single zero would
#' set the index to 1 whatever everyone else has, so the function stops. Negative
#' incomes are not accepted.
#'
#' At a high `epsilon` the index rests on a few of the lowest incomes, and most
#' samples hold too few of them. The value from a sample is then usually too low and
#' its interval too narrow, even with thousands of people. How high is too high
#' depends on how common very low incomes are. Where few people have next to nothing,
#' it went wrong somewhere between 2 and 4 in tests. Where many do, the interval
#' already fails at 2, and in the worst cases at 1.75. With `ci = TRUE` the function
#' warns when very low incomes in `x` are too common for the `epsilon` you chose, and
#' always above 2. See [iq_intervals].
#'
#' @param x Numeric vector of incomes, one for each person or household. Zeros
#'   are allowed when `epsilon` is below 1.
#' @param epsilon Aversion to inequality, a number above 0. Default `0.5`.
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_atkinson"`, a list with:
#' \describe{
#'   \item{value}{The index.}
#'   \item{epsilon}{The epsilon used.}
#'   \item{ede}{The equally distributed equivalent income: the income that, if
#'     everyone had it, would leave society as well off as now.}
#'   \item{mean_income}{The mean income.}
#'   \item{n}{Number of rows used.}
#'   \item{se}{Standard error.}
#'   \item{ci_lower, ci_upper, level}{The interval and its confidence level.}
#' }
#' `se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.
#'
#' @references
#' Atkinson, A. B. (1970). "On the measurement of inequality." *Journal of
#' Economic Theory*, 2(3), 244-263. \doi{10.1016/0022-0531(70)90039-6}
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#'
#' # A little and a lot of aversion to inequality
#' iq_atkinson(d$income, epsilon = 0.5)
#' iq_atkinson(d$income, epsilon = 2)
#'
#' # With survey weights and a confidence interval
#' iq_atkinson(d$income, weights = d$weight, ci = TRUE)
iq_atkinson <- function(x, weights = NULL, epsilon = 0.5, na.rm = FALSE,
                        ci = FALSE, R = 1000L, level = 0.95) {
  .check_number(epsilon, "epsilon", function(v) v > 0, "a number above 0")
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(
    x, weights, na.rm, zeros = epsilon <= 1 - 1e-7,
    hint = .gini_hint,
    zero_hint = "An {.arg epsilon} below 1 and {.fun iq_gini} accept zeros."
  ))
  measure <- .atkinson(epsilon)
  s <- .sample(d$x, d$w)
  value <- .warn_undefined(measure(s)$value)
  if (ci && !is.na(value)) .warn_epsilon(epsilon, s)
  mean_income <- sum(s$p * s$x)

  structure(
    c(list(value = value, epsilon = epsilon, ede = (1 - value) * mean_income,
           mean_income = mean_income, n = length(d$x)),
      .ci_fields(ci, d, list(measure), R, level, needs = 200)),
    class = "iq_atkinson"
  )
}

# The index averages x^(1 - epsilon), so its standard error needs the mean of
# x^(2 - 2 * epsilon). Suppose the share of people with less than x goes as x^k near
# zero, so that their density goes as x^(k - 1). The mean of x^(-m) is then finite only
# if x^(k - 1 - m) can be integrated down to zero, which takes k > m. So the standard
# error exists when k > 2 * epsilon - 2. Beyond that, the bootstrap has nothing to
# settle on, however large the sample. Simulations of the rule are in paper/coverage.R.
#
# Above 2 always warn. The lowest tenth is then too rough a guide: with a lognormal
# population, which has a k of its own at every income, intervals fail slowly.
.warn_epsilon <- function(epsilon, s, call = caller_env()) {
  if (epsilon <= 1 || (epsilon <= 2 && .lower_tail(s) >= 2 * epsilon - 2)) {
    return(invisible())
  }
  why <- if (epsilon > 2) "With {.arg epsilon} above 2" else
    "Very low incomes are common in {.arg x}, and with {.code epsilon = {epsilon}}"
  cli_warn(c(paste(why, "this interval can be far too narrow, even in a large sample: the index rests on a few of the lowest incomes."),
             "i" = "See {.code ?iq_intervals}."), call = call)
}

# Hill's (1975, doi:10.1214/aos/1176343247) estimate of k from the lowest tenth of
# people: one over the average of log(first income above them / their income)
.lower_tail <- function(s) {
  low <- which(cumsum(s$p) <= 0.1 + 1e-9)
  if (!length(low)) return(Inf)
  above <- s$x[length(low) + 1L]
  sum(s$p[low]) / sum(s$p[low] * log(above / s$x[low]))
}

#' @export
print.iq_atkinson <- function(x, ...) {
  cli_h1("Atkinson Index")
  cli_bullets(c(
    "*" = "Value: {.val {round(x$value, 4)}}",
    "*" = "Epsilon: {.val {x$epsilon}}",
    "*" = "Equally distributed equivalent income: {.val {round(x$ede, 2)}}",
    "*" = "Mean income: {.val {round(x$mean_income, 2)}}",
    "*" = "Observations: {.val {x$n}}"
  ))
  .print_interval(x)
  invisible(x)
}
