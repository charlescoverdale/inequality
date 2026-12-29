#' Percentile ratio
#'
#' Divides the income at one percentile by the income at another. P90/P10 is the
#' most common: the income that 90% of people fall below, over the income that 10%
#' fall below. P80/P20 and P50/P10 are also used.
#'
#' A percentile is the first income at which that share of the people has been
#' counted. If the count lands exactly between two people, their incomes are
#' averaged (type 2 in [stats::quantile()], whose default is type 7). A weight of
#' 3 gives the same answer as three identical rows.
#'
#' If the lower percentile is zero or negative, the ratio has no meaning and the
#' function returns `NA` with a warning.
#'
#' @param upper,lower The two percentiles, from 0 to 100. Defaults `90` and `10`.
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_percentile_ratio"`, a list with:
#' \describe{
#'   \item{ratio}{The ratio, or `NA` if it is undefined.}
#'   \item{upper_value, lower_value}{The incomes at the two percentiles.}
#'   \item{upper, lower}{The percentiles used.}
#'   \item{n}{Number of rows used.}
#'   \item{se}{Standard error, from the bootstrap.}
#'   \item{ci_lower, ci_upper, level}{The interval and its confidence level.}
#' }
#' `se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#' iq_percentile_ratio(d$income)
#'
#' # P80/P20, with survey weights and a confidence interval
#' iq_percentile_ratio(d$income, weights = d$weight, upper = 80, lower = 20,
#'                     ci = TRUE)
iq_percentile_ratio <- function(x, weights = NULL, upper = 90, lower = 10,
                                na.rm = FALSE,
                                ci = FALSE, R = 1000L, level = 0.95) {
  between <- function(v) v >= 0 && v <= 100
  .check_number(upper, "upper", between, "a percentile from 0 to 100, for example 90")
  .check_number(lower, "lower", between, "a percentile from 0 to 100, for example 10")
  if (upper <= lower) {
    cli_abort("{.arg upper} must be above {.arg lower}: they are {upper} and {lower}.")
  }
  if (upper <= 1) {
    cli_abort("{.arg upper} and {.arg lower} are percentiles from 0 to 100: write 90 and 10, not 0.9 and 0.1.")
  }
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(x, weights, na.rm, negatives = "keep"))

  probs <- c(lower, upper) / 100
  s <- .sample(d$x, d$w)
  at <- .quantile_sorted(s$x, s$p, probs)
  measure <- .percentile_ratio(probs)
  ratio <- measure(s)
  if (is.na(ratio)) {
    cli_warn("The income at P{lower} is {at[1L]}, so the ratio has no meaning. Returning {.val {NA}}.")
  }

  structure(
    c(list(ratio = ratio, upper_value = at[2L], lower_value = at[1L],
           upper = upper, lower = lower, n = length(d$x)),
      .ci_fields(ci, d, list(), R, level, plain = list(measure))),
    class = "iq_percentile_ratio"
  )
}

#' @export
print.iq_percentile_ratio <- function(x, ...) {
  cli_h1("Percentile Ratio (P{x$upper}/P{x$lower})")
  cli_bullets(c(
    "*" = "Ratio: {.val {round(x$ratio, 2)}}",
    "*" = "P{x$upper}: {.val {round(x$upper_value, 2)}}",
    "*" = "P{x$lower}: {.val {round(x$lower_value, 2)}}",
    "*" = "Observations: {.val {x$n}}"
  ))
  .print_interval(x, digits = 2)
  invisible(x)
}
