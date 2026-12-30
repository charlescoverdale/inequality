#' Gini coefficient
#'
#' Computes the Gini coefficient of a set of incomes. It is 0 when everyone has
#' the same and higher the more unequal incomes are. It equals twice the area
#' between the Lorenz curve and the line of equality, and half the average gap
#' between two people's incomes divided by the mean.
#'
#' With `n` people the highest possible value is `(n - 1) / n`, when one person
#' has everything, so the Gini of a small sample is a little too low.
#' `gini_corrected` multiplies it by `n / (n - 1)`, as Davidson (2009) suggests,
#' and the interval is built around that value. In a sample of 1,000 the two
#' differ by a tenth of one percent. With weights it does the same job by leaving
#' out the pairs in which a person is compared with themselves. That step is this
#' package's own: see [iq_intervals].
#'
#' Wealth and business income can be negative. With `negatives = "keep"` the same
#' formula is used and the result can be above 1. When the mean is zero or below,
#' the Gini has no meaning, and the function returns `NA` with a warning. The
#' GiniWegNeg package has versions of the Gini made for negative values.
#'
#' @param x Numeric vector of incomes, one for each person or household.
#' @param weights Optional numeric vector of survey weights: how many people each
#'   row stands for. Rows with a weight of zero are left out.
#' @param na.rm Remove rows with missing values? Default `FALSE`, which stops if
#'   there are any.
#' @param ci Compute a confidence interval? Default `FALSE`. See [iq_intervals]
#'   for the method, and for how often the intervals held the true value in
#'   tests.
#' @param R Number of bootstrap samples, 100 or more. Default `1000`.
#' @param level Confidence level, between 0 and 1. Default `0.95`.
#' @param negatives `"error"` (default) stops if `x` has negative values. `"keep"`
#'   allows them.
#'
#' @return An object of class `"iq_gini"`, a list with:
#' \describe{
#'   \item{gini}{The Gini coefficient, or `NA` if it is undefined.}
#'   \item{gini_corrected}{The Gini corrected for the size of the sample.}
#'   \item{n}{Number of rows used.}
#'   \item{se}{Standard error, from equation 19 of Davidson (2009). With unequal
#'     weights, from the change in the Gini with each weight: see [iq_intervals].}
#'   \item{ci_lower, ci_upper, level}{The interval and its confidence level.}
#'   \item{has_negatives}{`TRUE` if `x` has negative values.}
#' }
#' `se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.
#'
#' @references
#' Davidson, R. (2009). "Reliable inference for the Gini index." *Journal of
#' Econometrics*, 150(1), 30-40. \doi{10.1016/j.jeconom.2008.11.004}
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#' iq_gini(d$income)
#'
#' # With survey weights and a confidence interval
#' iq_gini(d$income, weights = d$weight, ci = TRUE)
#'
#' # Wealth can be negative
#' wealth <- c(-5000, -1000, 0, 5000, 20000, 80000, 250000)
#' iq_gini(wealth, negatives = "keep")
iq_gini <- function(x, weights = NULL, na.rm = FALSE,
                    ci = FALSE, R = 1000L, level = 0.95,
                    negatives = c("error", "keep")) {
  negatives <- .check_negatives(negatives)
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(x, weights, na.rm, negatives, hint = .keep_hint))

  s <- .sample(d$x, d$w)
  gini <- .gini(s)
  if (is.na(gini)) {
    cli_warn("The mean of {.arg x} is zero or below, so the Gini is undefined. Returning {.val {NA}}.")
  }
  corrected <- .gini_corrected(s)$value
  if (ci && !is.na(gini) && is.na(corrected)) {
    cli_warn("No interval: with these weights and negative values, the Gini cannot be corrected for sample size.")
  }
  any_negative <- d$x[1L] < 0

  structure(
    c(list(gini = gini, gini_corrected = corrected, n = length(d$x)),
      .ci_fields(ci, d, list(.gini_corrected), R, level,
                 most = if (any_negative) Inf else 1),
      list(has_negatives = any_negative)),
    class = "iq_gini"
  )
}

.keep_hint <- "Set {.code negatives = \"keep\"} to allow them."
.gini_hint <- "{.fun iq_gini} accepts them with {.code negatives = \"keep\"}."

#' @export
print.iq_gini <- function(x, ...) {
  cli_h1("Gini Coefficient")
  cli_bullets(c(
    "*" = "Gini: {.val {round(x$gini, 4)}}",
    "*" = if (!is.null(x$level)) "Corrected for sample size: {.val {round(x$gini_corrected, 4)}}",
    "*" = "Observations: {.val {x$n}}"
  ))
  .print_interval(x)
  if (x$has_negatives) {
    cli_bullets(c("!" = "Some values are negative, so the Gini can be above 1."))
  }
  invisible(x)
}
