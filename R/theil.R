#' Theil and other generalised entropy indices
#'
#' Computes the Theil T index, the Theil L index (also called the mean log
#' deviation), or any other generalised entropy index GE(alpha). They are 0 when
#' everyone has the same and have no fixed upper limit.
#'
#' These are the only inequality measures that ignore the units of income, fall
#' when a richer person gives to a poorer one, and split exactly into inequality
#' between and within groups (Shorrocks 1980). [iq_decompose()] does the split.
#'
#' A higher alpha makes the index more sensitive to very high incomes; close to 0
#' it is most sensitive to very low ones. Theil T is GE(1) and Theil L is GE(0).
#' GE(2) is half the squared coefficient of variation.
#'
#' Theil L needs every income to be above zero, because it takes logs. The others
#' accept zeros. None accepts negative incomes.
#'
#' The \CRANpkg{ineq} package numbers the two Theil indices the other way round:
#' `ineq::Theil(x, parameter = 0)` is Theil T here, and `parameter = 1` is Theil L.
#'
#' @param x Numeric vector of incomes, one for each person or household. Zeros
#'   are allowed except for Theil L.
#' @param index `"T"` for Theil T (the default), `"L"` for Theil L, or a number of
#'   0 or more for GE(alpha).
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_theil"`, a list with:
#' \describe{
#'   \item{value}{The index.}
#'   \item{alpha}{The alpha used.}
#'   \item{index_name}{The name of the index.}
#'   \item{n}{Number of rows used.}
#'   \item{se}{Standard error.}
#'   \item{ci_lower, ci_upper, level}{The interval and its confidence level.}
#' }
#' `se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.
#'
#' @references
#' Shorrocks, A. F. (1980). "The Class of Additively Decomposable Inequality
#' Measures." *Econometrica*, 48(3), 613-625. \doi{10.2307/1913126}
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#'
#' iq_theil(d$income)
#' iq_theil(d$income, index = "L")
#'
#' # With survey weights and a confidence interval
#' iq_theil(d$income, weights = d$weight, ci = TRUE)
iq_theil <- function(x, weights = NULL, index = "T", na.rm = FALSE,
                     ci = FALSE, R = 1000L, level = 0.95) {
  index <- .check_index(index)
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(
    x, weights, na.rm, zeros = index$alpha != 0,
    hint = .gini_hint,
    zero_hint = "{.code iq_theil(index = \"T\")} and {.fun iq_gini} accept zeros."
  ))
  measure <- .entropy(index$alpha)
  value <- .warn_undefined(.check_size(measure(.sample(d$x, d$w))$value, index$alpha))

  structure(
    c(list(value = value, alpha = index$alpha, index_name = index$name,
           n = length(d$x)),
      .ci_fields(ci, d, list(measure), R, level, most = Inf,
                 needs = if (index$alpha == 0) 30 else 200)),
    class = "iq_theil"
  )
}

# Nothing but zeros: the mean is zero, and a relative index divides by it
.warn_undefined <- function(value, call = caller_env()) {
  if (is.na(value)) {
    cli_warn("Every value of {.arg x} is zero, so the index is undefined. Returning {.val {NA}}.", call = call)
  }
  value
}

# A high alpha raises the top income to a power too large for a computer
.check_size <- function(value, alpha, call = caller_env()) {
  if (is.infinite(value) || is.nan(value)) {
    cli_abort("{.arg index} is too high for these data: GE({alpha}) is too large a number to store.", call = call)
  }
  value
}

#' @export
print.iq_theil <- function(x, ...) {
  cli_h1("{x$index_name}")
  cli_bullets(c(
    "*" = "Value: {.val {round(x$value, 4)}}",
    "*" = "Observations: {.val {x$n}}"
  ))
  .print_interval(x)
  invisible(x)
}
