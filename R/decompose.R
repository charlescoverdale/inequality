#' Inequality between and within groups
#'
#' Splits a generalised entropy index in two: the inequality that comes from
#' groups having different average incomes, and the inequality inside each group.
#' The two parts add up exactly to the total.
#'
#' `between` is the index that would remain if everyone had the average income of
#' their group. `within` adds up the groups' own indices, each times a weight. The
#' weights are income shares for Theil T and population shares for Theil L
#' (Bourguignon 1979), so for those two it is an average of the groups. For any other
#' index the weights are the population share times the group's relative mean to the
#' power alpha, which need not add up to 1. The Gini does not split this way.
#'
#' `within` is not what would be left if every group had the same mean, except for
#' Theil L. For the others, equal means would also change the weights.
#'
#' There is no confidence interval.
#'
#' @param group The group of each person: text, a factor or numbers, as long as
#'   `x`. Rows with a missing group are removed if `na.rm = TRUE`.
#' @inheritParams iq_theil
#'
#' @return An object of class `"iq_decomposition"`, a list with:
#' \describe{
#'   \item{total}{The index for everyone.}
#'   \item{between, within}{The two parts.}
#'   \item{groups}{A data frame with one row for each group and columns `group`,
#'     `n` (rows), `mean_income`, `pop_share`, `income_share` and `within_ge` (the
#'     index inside that group).}
#'   \item{index_name}{The name of the index.}
#' }
#'
#' @references
#' Bourguignon, F. (1979). "Decomposable Income Inequality Measures."
#' *Econometrica*, 47(4), 901-920. \doi{10.2307/1914138}
#'
#' @export
#' @examples
#' d <- iq_sample_data("grouped")
#' iq_decompose(d$income, d$group, weights = d$weight)
#'
#' # The same split for Theil L
#' iq_decompose(d$income, d$group, weights = d$weight, index = "L")
iq_decompose <- function(x, group, weights = NULL, index = "T", na.rm = FALSE) {
  if (missing(group) || !is.atomic(group) || length(group) != length(x)) {
    cli_abort("{.arg group} must give one group for each value of {.arg x}.")
  }
  group <- as.character(group)
  index <- .check_index(index)
  d <- .check_data(x, weights, na.rm, zeros = index$alpha != 0,
                   zero_hint = "{.code index = \"T\"} accepts zeros.",
                   missing = is.na(group))
  group <- group[d$keep]
  if (!any(d$x > 0)) {
    cli_abort("Every value of {.arg x} is zero, so there is nothing to split.")
  }

  measure <- .entropy(index$alpha)
  total <- .check_size(measure(.sample(d$x, d$weights))$value, index$alpha)
  mean_income <- sum(d$weights * d$x)

  names <- unique(group)
  rows <- lapply(names, function(g) {
    i <- group == g
    pop <- sum(d$weights[i])
    average <- sum(d$weights[i] * d$x[i]) / pop
    # A group in which everyone has zero has no inequality inside it
    inside <- if (average > 0) measure(.sample(d$x[i], d$weights[i]))$value else 0
    data.frame(group = g, n = sum(i), mean_income = average, pop_share = pop,
               income_share = pop * average / mean_income, within_ge = inside,
               stringsAsFactors = FALSE)
  })
  groups <- do.call(rbind, rows)

  alpha <- index$alpha
  within <- sum(groups$pop_share * (groups$mean_income / mean_income)^alpha * groups$within_ge)
  between <- measure(.sample(groups$mean_income, groups$pop_share))$value

  structure(
    list(total = total, between = between, within = within,
         groups = groups, index_name = index$name),
    class = "iq_decomposition"
  )
}

#' @export
print.iq_decomposition <- function(x, ...) {
  share <- function(part) {
    if (x$total > 0) paste0(" (", round(100 * part / x$total, 1), "%)") else ""
  }
  cli_h1("Between and Within Groups ({x$index_name})")
  cli_bullets(c(
    "*" = "Total: {.val {round(x$total, 4)}}",
    "*" = "Between: {.val {round(x$between, 4)}}{share(x$between)}",
    "*" = "Within: {.val {round(x$within, 4)}}{share(x$within)}"
  ))
  cli_h2("Groups")
  for (i in seq_len(nrow(x$groups))) {
    g <- x$groups[i, ]
    line <- paste0(
      g$group, ": n=", g$n,
      ", mean=", round(g$mean_income, 0),
      ", pop=", round(g$pop_share * 100, 1), "%",
      ", income=", round(g$income_share * 100, 1), "%"
    )
    cli_bullets(c("*" = "{line}"))
  }
  invisible(x)
}
