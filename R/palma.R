#' Palma ratio
#'
#' Computes the Palma ratio: the income share of the richest 10% divided by that
#' of the poorest 40%. A ratio of 2 means that the top tenth receives twice as
#' much as the bottom four tenths. When everyone has the same it is 0.25.
#'
#' Palma (2011) used this ratio to compare countries, and found that the half of the
#' population in between tends to get about half of national income, so that
#' countries differ mainly in how the rest is split between the top and the bottom.
#' Cobham and Sumner (2013) named the ratio after Palma and make the case for it as a
#' measure for policy.
#'
#' If the poorest 40% have no income between them, or a negative one, the ratio
#' has no meaning and the function returns `NA` with a warning.
#'
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_palma"`, a list with:
#' \describe{
#'   \item{palma}{The Palma ratio, or `NA` if it is undefined.}
#'   \item{top10_share, bottom40_share}{The two income shares, from 0 to 1.}
#'   \item{n}{Number of rows used.}
#'   \item{se}{Standard error.}
#'   \item{ci_lower, ci_upper, level}{The interval and its confidence level.}
#' }
#' `se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.
#'
#' @references
#' Palma, J. G. (2011). "Homogeneous Middles vs. Heterogeneous Tails, and the End
#' of the 'Inverted-U': It's All About the Share of the Rich." *Development and
#' Change*, 42(1), 87-153. \doi{10.1111/j.1467-7660.2011.01694.x}
#'
#' Cobham, A. and Sumner, A. (2013). "Is It All About the Tails? The Palma Measure
#' of Income Inequality." *SSRN Electronic Journal*. \doi{10.2139/ssrn.2366974}
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#' iq_palma(d$income)
#'
#' # With survey weights and a confidence interval
#' iq_palma(d$income, weights = d$weight, ci = TRUE)
iq_palma <- function(x, weights = NULL, na.rm = FALSE,
                     ci = FALSE, R = 1000L, level = 0.95,
                     negatives = c("error", "keep")) {
  negatives <- .check_negatives(negatives)
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(x, weights, na.rm, negatives, hint = .keep_hint))

  s <- .sample(d$x, d$w)
  palma <- .palma(s)$value
  if (is.na(palma)) {
    cli_warn("The poorest 40% have no income above zero, so the Palma ratio is undefined. Returning {.val {NA}}.")
  }

  structure(
    c(list(palma = palma,
           top10_share = .share(0.9, 1)(s)$value,
           bottom40_share = .share(0, 0.4)(s)$value,
           n = length(d$x)),
      .ci_fields(ci, d, list(.palma), R, level, most = Inf, needs = 200)),
    class = "iq_palma"
  )
}

#' @export
print.iq_palma <- function(x, ...) {
  cli_h1("Palma Ratio")
  cli_bullets(c(
    "*" = "Palma ratio: {.val {round(x$palma, 4)}}",
    "*" = "Top 10% share: {.val {round(x$top10_share * 100, 1)}}%",
    "*" = "Bottom 40% share: {.val {round(x$bottom40_share * 100, 1)}}%",
    "*" = "Observations: {.val {x$n}}"
  ))
  .print_interval(x)
  invisible(x)
}
