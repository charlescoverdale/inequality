#' Several inequality measures side by side
#'
#' Computes nine measures for the same data and returns them in one table: the
#' Gini, Theil T and L, the Atkinson index at two levels of aversion, the Palma
#' ratio, the Hoover index, P90/P10 and P80/P20. Different measures look at
#' different parts of the distribution, so it is worth seeing whether they agree.
#'
#' The Hoover index is the share of all income that would have to change hands to
#' give everyone the same. The others have their own functions and help pages, and
#' the table gives the same answers.
#'
#' A measure that is undefined for your data is `NA`, with a warning that names it.
#' Theil L and the Atkinson index at 1 need every income to be above zero. With
#' `negatives = "keep"`, negative values rule out all Theil and Atkinson rows as
#' well, and rows that divide by something that is zero or below are `NA`.
#'
#' With `ci = TRUE`, all intervals come from the same bootstrap samples, which
#' is quicker than calling each function.
#'
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_comparison"`, a list with:
#' \describe{
#'   \item{table}{A data frame with columns `measure` and `value`, and `ci_lower`
#'     and `ci_upper` if `ci = TRUE`.}
#'   \item{n}{Number of rows used.}
#'   \item{level}{The confidence level, or `NULL`.}
#'   \item{gini_corrected}{The Gini corrected for the size of the sample, as in
#'     [iq_gini()], if `ci = TRUE`. Its interval is built around this value, which
#'     is a little above the one in the table, so in a very small sample the value
#'     in the table can lie below the interval.}
#' }
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#' iq_compare(d$income, weights = d$weight)
#'
#' # An interval for every row
#' iq_compare(d$income, weights = d$weight, ci = TRUE)
iq_compare <- function(x, weights = NULL, na.rm = FALSE,
                       ci = FALSE, R = 1000L, level = 0.95,
                       negatives = c("error", "keep")) {
  negatives <- .check_negatives(negatives)
  .check_ci(ci, R, level)
  d <- .sorted(.check_data(x, weights, na.rm, negatives, hint = .keep_hint))
  any_negative <- d$x[1L] < 0

  # The logs and powers in these four rows have no value for negative incomes
  positive <- function(f) if (any_negative) function(s) .undefined else f
  measures <- list(
    "Gini"             = .gini_corrected,
    "Theil T (GE1)"    = positive(.entropy(1)),
    "Theil L (GE0)"    = positive(.entropy(0)),
    "Atkinson (e=0.5)" = positive(.atkinson(0.5)),
    "Atkinson (e=1.0)" = positive(.atkinson(1)),
    "Palma ratio"      = .palma,
    "Hoover"           = .hoover
  )
  ratios <- list("P90/P10" = .percentile_ratio(c(0.1, 0.9)),
                 "P80/P20" = .percentile_ratio(c(0.2, 0.8)))

  s <- .sample(d$x, d$w)
  value <- c(vapply(measures, function(f) f(s)$value, numeric(1)),
             vapply(ratios, function(f) f(s), numeric(1)))
  value[["Gini"]] <- .gini(s)
  table <- data.frame(measure = names(value), value = unname(value),
                      stringsAsFactors = FALSE)
  undefined <- table$measure[is.na(table$value)]
  if (length(undefined)) {
    cli_warn("{cli::qty(undefined)}Undefined for these data, so {.val {NA}}: {undefined}.")
  }

  if (ci) {
    # As iq_percentile_ratio() does
    for (r in setdiff(names(ratios), undefined)) {
      .warn_beyond(s, if (r == "P90/P10") c(0.1, 0.9) else c(0.2, 0.8), level,
                   what = paste("The interval for", r))
    }
    free <- if (any_negative) Inf else 1
    i <- .intervals(d, measures, R, level,
                    most = c(free, Inf, Inf, 1, 1, Inf, free), plain = ratios,
                    needs = setNames(c(30, 200, 30, 200, 200, 200, 30, 30, 30), table$measure))
    table$ci_lower <- i$lower
    table$ci_upper <- i$upper
  }

  structure(list(table = table, n = length(d$x), level = if (ci) level else NULL,
                 gini_corrected = if (ci) measures$Gini(s)$value),
            class = "iq_comparison")
}

#' @export
print.iq_comparison <- function(x, ...) {
  cli_h1("Inequality Comparison (n = {x$n})")
  tbl <- x$table
  for (i in seq_len(nrow(tbl))) {
    line <- paste(tbl$measure[i], if (is.na(tbl$value[i])) "NA" else
      formatC(tbl$value[i], format = "f", digits = 4))
    if (!is.null(x$level) && !is.na(tbl$value[i])) {
      line <- paste0(line, ", ", .show_interval(tbl$ci_lower[i], tbl$ci_upper[i]))
    }
    cli_bullets(c("*" = "{line}"))
  }
  if (!is.null(x$level)) {
    cli_bullets(c("i" = "{100 * x$level}% intervals in brackets."))
    if (!is.na(tbl$ci_lower[1L])) {
      cli_bullets(c("i" = "The interval for the Gini is built around the Gini corrected for sample size, {round(x$gini_corrected, 4)}."))
    }
  }
  invisible(x)
}
