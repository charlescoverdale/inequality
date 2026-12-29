#' Income shares
#'
#' Computes the share of total income that goes to each part of the population,
#' from poorest to richest. By default the parts are the bottom 50%, the next 40%
#' (P50 to P90), the next 9% (P90 to P99) and the top 1%. The share of the top
#' 10% is the last two added together.
#'
#' Shares are read off the Lorenz curve, with straight lines between people. A
#' person at a threshold is split between the two parts, so the shares always add
#' to 1.
#'
#' The top 1% of a small sample is a handful of people, and the very rich are
#' often missing from it, so the share comes out too low and its interval too
#' narrow. The function warns when a part rests on less than one person, and with
#' `ci = TRUE` when any part rests on fewer than about 10. Uneven weights count as
#' fewer people.
#'
#' With `negatives = "keep"`, a part can have a negative share and others more
#' than 100%. The function warns when values are negative. If total income is
#' zero or below, shares have no meaning and are `NA`, with a warning.
#'
#' @param breaks Where to cut the population, as cumulative shares in increasing
#'   order, ending with 1. Default `c(0.50, 0.90, 0.99, 1.00)`.
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_shares"`, a list with:
#' \describe{
#'   \item{shares}{A data frame with one row for each part and columns `segment`,
#'     `pop_share` and `income_share` (both from 0 to 1), and `ci_lower` and
#'     `ci_upper` if `ci = TRUE`.}
#'   \item{n}{Number of rows used.}
#'   \item{level}{The confidence level, or `NULL`.}
#'   \item{has_negatives}{`TRUE` if `x` has negative values.}
#' }
#'
#' @references
#' Beach, C. M. and Davidson, R. (1983). "Distribution-Free Statistical Inference
#' with Lorenz Curves and Income Shares." *The Review of Economic Studies*, 50(4),
#' 723-735. \doi{10.2307/2297772}
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#' iq_shares(d$income, weights = d$weight)
#'
#' # Fifths of the population, with confidence intervals
#' iq_shares(d$income, weights = d$weight, breaks = c(0.2, 0.4, 0.6, 0.8, 1),
#'           ci = TRUE)
iq_shares <- function(x, weights = NULL,
                      breaks = c(0.50, 0.90, 0.99, 1.00),
                      na.rm = FALSE,
                      ci = FALSE, R = 1000L, level = 0.95,
                      negatives = c("error", "keep")) {
  # Running totals such as cumsum(rep(0.1, 10)) can miss 1 by a rounding error
  last <- length(breaks)
  if (is.numeric(breaks) && last && isTRUE(abs(breaks[last] - 1) < 1e-9)) breaks[last] <- 1
  if (!is.numeric(breaks) || length(breaks) < 2L || anyNA(breaks) ||
      any(breaks <= 0) || any(diff(breaks) <= 0) || breaks[length(breaks)] != 1) {
    cli_abort(c("{.arg breaks} must be two or more increasing numbers above 0, ending with 1.",
                "i" = "For example {.code c(0.5, 0.9, 1)}."))
  }
  negatives <- .check_negatives(negatives)
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(x, weights, na.rm, negatives, hint = .keep_hint))
  any_negative <- d$x[1L] < 0

  from <- c(0, breaks[-length(breaks)])
  parts <- Map(.share, from, breaks)
  s <- .sample(d$x, d$w)
  shares <- data.frame(
    segment = .segment_labels(breaks),
    pop_share = breaks - from,
    income_share = vapply(parts, function(f) f(s)$value, numeric(1)),
    stringsAsFactors = FALSE
  )

  people <- mapply(.people_in, from, breaks, MoreArgs = list(s = s))
  if (anyNA(shares$income_share)) {
    cli_warn("Total income is zero or below, so income shares are undefined. Returning {.val {NA}}.")
  } else {
    if (any_negative) {
      cli_warn("{.arg x} has negative values, so some shares can be below 0 or above 1.")
    }
    if (any(people < 1 - 1e-6)) {
      few <- shares$segment[people < 1 - 1e-6]
      cli_warn("These data are too few for {.val {few}}: less than one person. The share is unreliable.")
    }
  }

  if (ci) {
    if (!anyNA(shares$income_share)) .warn_parts(shares$segment, people)
    i <- .intervals(d, parts, R, level,
                    least = if (any_negative) -Inf else 0,
                    most = if (any_negative) Inf else 1, needs = 200)
    shares$ci_lower <- i$lower
    shares$ci_upper <- i$upper
  }

  structure(list(shares = shares, n = length(d$x),
                 level = if (ci) level else NULL,
                 has_negatives = any_negative),
            class = "iq_shares")
}

# In paper/coverage.R and in tests of other thin parts, the interval for a share
# held the true value too rarely when the part had fewer than about 10 people. The
# very top and the very bottom suffer most, and the middle least.
.warn_parts <- function(segment, people, call = caller_env()) {
  thin <- people < 10 - 1e-6
  if (!any(thin)) return(invisible())
  named <- paste0(segment[thin], " (", signif(people[thin], 2), ")")
  cli_warn(c("{cli::qty(sum(thin))}{?The interval/Intervals} for {?this part/these parts} may be too narrow, because {?it rests/they rest} on few people: {named}.",
             "i" = "Each needs about 10. Take wider parts, or see {.code ?iq_intervals}."), call = call)
}

# Segment names from the breaks, with as many decimals as it takes to tell
# them apart (P99-P99.9, Top 0.1%) and to be within 0.005 of a percent
#' @noRd
.segment_labels <- function(breaks) {
  pct <- 100 * c(0, breaks)
  for (digits in 0:8) {
    shown <- round(pct, digits)
    if (!anyDuplicated(shown) && all(abs(shown - pct) < 0.005)) break
  }
  lo <- shown[-length(shown)]
  hi <- shown[-1L]
  ifelse(lo == 0, paste0("Bottom ", hi, "%"),
         ifelse(hi == 100, paste0("Top ", round(100 - lo, digits), "%"),
                paste0("P", lo, "-P", hi)))
}

#' @export
print.iq_shares <- function(x, ...) {
  cli_h1("Income Shares")
  for (i in seq_len(nrow(x$shares))) {
    s <- x$shares[i, ]
    income <- if (is.na(s$income_share)) "undefined share" else paste0(round(100 * s$income_share, 1), "%")
    line <- paste0(s$segment, ": ", income, " of income (",
                   signif(100 * s$pop_share, 3), "% of population)")
    if (!is.null(x$level)) {
      line <- paste0(line, ", ", .show_interval(100 * s$ci_lower, 100 * s$ci_upper, 1))
    }
    cli_bullets(c("*" = "{line}"))
  }
  cli_bullets(c("*" = "Observations: {.val {x$n}}"))
  if (!is.null(x$level)) {
    cli_bullets(c("i" = "{100 * x$level}% intervals in brackets, in percent of income."))
  }
  invisible(x)
}
