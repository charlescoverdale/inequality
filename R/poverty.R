#' Poverty measures
#'
#' Computes three measures of poverty for a poverty line that you choose. They are
#' the Foster, Greer and Thorbecke (1984) family, each answering one more question
#' than the last:
#'
#' * **Headcount**: what share of people are below the line?
#' * **Gap**: how far below? The average shortfall as a share of the line, with a
#'   shortfall of zero for people above it.
#' * **Severity**: the average of the squared shortfalls, which counts people far
#'   below the line for more.
#'
#' Someone exactly on the line does not count as poor. Foster, Greer and Thorbecke
#' (1984) did count them; their review of 2010 does as this function does. Only the
#' headcount depends on it.
#'
#' Intervals take the line as known. If you set it from the same data, for example
#' at 60% of the median, they leave out that extra uncertainty.
#'
#' The interval for the headcount is Wilson's, which also works when nobody in the
#' sample is poor. The other two use the bootstrap; see [iq_intervals]. They need
#' about 10 people below the line to be reliable (Davidson and Flachaire 2007), and
#' the function warns when there are fewer.
#'
#' @param line The poverty line: one number above zero, in the units of `x`.
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_poverty"`, a list with:
#' \describe{
#'   \item{headcount, gap, severity}{The three measures, from 0 to 1.}
#'   \item{line}{The poverty line.}
#'   \item{n}{Number of rows used.}
#'   \item{n_poor}{Number of rows below the line.}
#'   \item{ci}{If `ci = TRUE`, a list with `headcount`, `gap` and `severity`, each
#'     with `lower` and `upper`. Otherwise `NULL`.}
#'   \item{level}{The confidence level, or `NULL`.}
#' }
#'
#' @references
#' Davidson, R. and Flachaire, E. (2007). "Asymptotic and bootstrap inference for
#' inequality and poverty measures." *Journal of Econometrics*, 141(1), 141-166.
#' \doi{10.1016/j.jeconom.2007.01.009}
#'
#' Foster, J., Greer, J. and Thorbecke, E. (1984). "A Class of Decomposable Poverty
#' Measures." *Econometrica*, 52(3), 761-766. \doi{10.2307/1913475}
#'
#' Foster, J., Greer, J. and Thorbecke, E. (2010). "The Foster-Greer-Thorbecke (FGT)
#' poverty measures: 25 years later." *The Journal of Economic Inequality*, 8(4),
#' 491-524. \doi{10.1007/s10888-010-9136-1}
#'
#' Wilson, E. B. (1927). "Probable Inference, the Law of Succession, and
#' Statistical Inference." *Journal of the American Statistical Association*,
#' 22(158), 209-212. \doi{10.1080/01621459.1927.10502953}
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#' iq_poverty(d$income, line = 20000)
#'
#' # With survey weights and confidence intervals
#' iq_poverty(d$income, line = 20000, weights = d$weight, ci = TRUE)
iq_poverty <- function(x, line, weights = NULL, na.rm = FALSE,
                       ci = FALSE, R = 1000L, level = 0.95) {
  if (missing(line)) {
    cli_abort("{.arg line} is missing. Give the poverty line, in the units of {.arg x}.")
  }
  .check_number(line, "line", function(v) v > 0, "one number above zero")
  line <- as.numeric(line)
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(x, weights, na.rm))

  measures <- lapply(c(headcount = 0, gap = 1, severity = 2), .fgt, line = line)
  s <- .sample(d$x, d$w)
  now <- lapply(measures, function(f) f(s))
  n_poor <- sum(d$x < line)

  limits <- NULL
  if (ci) {
    head <- .wilson(s, now$headcount$value, .se(s, now$headcount$terms), level)
    # Poor people with uneven weights count as fewer
    poor <- .people_in(s, 0, now$headcount$value)
    if (n_poor > 0L && poor < 10 - 1e-6) {
      worth <- if (poor < n_poor - 0.5) paste0(", worth ", signif(poor, 2), " with equal weights") else ""
      cli_warn("Only {n_poor} {?person is/people are} below the line{worth}. Intervals for the gap and the severity need about 10 to be reliable.")
    }
    if (n_poor == 0L) {
      .warn_few(s, 30, top = FALSE)
      cli_warn("Nobody is below the line, so there is no interval for the gap or the severity.")
      i <- data.frame(lower = c(NA_real_, NA_real_), upper = c(NA_real_, NA_real_))
    } else {
      i <- .intervals(d, measures[c("gap", "severity")], R, level, top = FALSE)
    }
    limits <- list(headcount = list(lower = head[1L], upper = head[2L]),
                   gap = list(lower = i$lower[1L], upper = i$upper[1L]),
                   severity = list(lower = i$lower[2L], upper = i$upper[2L]))
  }

  structure(
    c(lapply(now, `[[`, "value"),
      list(line = line, n = length(d$x), n_poor = n_poor, ci = limits,
           level = if (ci) level else NULL)),
    class = "iq_poverty"
  )
}

#' @export
print.iq_poverty <- function(x, ...) {
  cli_h1("Poverty Measures (line = {round(x$line, 2)})")
  show <- function(name, value, scale = 1, digits = 4, unit = "") {
    line <- paste0(name, ": ", round(scale * value, digits), unit)
    if (!is.null(x$ci)) {
      ci <- x$ci[[tolower(name)]]
      line <- paste0(line, ", ", .show_interval(scale * ci$lower, scale * ci$upper, digits))
    }
    line
  }
  cli_bullets(c(
    "*" = "{show('Headcount', x$headcount, 100, 1, '%')}",
    "*" = "{show('Gap', x$gap)}",
    "*" = "{show('Severity', x$severity)}",
    "*" = "Below the line: {.val {x$n_poor}} of {.val {x$n}} observations"
  ))
  if (!is.null(x$ci)) {
    cli_bullets(c("i" = "{100 * x$level}% intervals in brackets."))
  }
  invisible(x)
}
