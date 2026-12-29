#' Lorenz curve
#'
#' Computes the Lorenz curve: line people up from poorest to richest, and it gives
#' the share of all income held by the poorest 10%, 20% and so on. If everyone had
#' the same it would be a straight diagonal line. Twice the area between the curve
#' and that line is the Gini coefficient. Use `plot()` to draw it.
#'
#' Zeros are allowed and negative incomes are not. If every income is zero there
#' is no curve, and the function stops.
#'
#' @inheritParams iq_gini
#'
#' @return An object of class `"iq_lorenz"`, a list with:
#' \describe{
#'   \item{curve}{A data frame with columns `cum_pop` and `cum_income`, the shares
#'     of people and of income counted so far. It starts at 0, 0 and ends at 1, 1.}
#'   \item{gini}{The Gini coefficient.}
#'   \item{n}{Number of rows used.}
#' }
#'
#' @references
#' Lorenz, M. O. (1905). "Methods of Measuring the Concentration of Wealth."
#' *Publications of the American Statistical Association*, 9(70), 209-219.
#' \doi{10.2307/2276207}
#'
#' @export
#' @examples
#' d <- iq_sample_data("income")
#' lorenz <- iq_lorenz(d$income, weights = d$weight)
#' lorenz
#' plot(lorenz)
iq_lorenz <- function(x, weights = NULL, na.rm = FALSE) {
  d <- .sorted(.check_data(x, weights, na.rm))
  s <- .sample(d$x, d$w)
  if (!any(d$x > 0)) {
    cli_abort("Every value of {.arg x} is zero, so there is no Lorenz curve.")
  }

  people <- cumsum(s$p)
  income <- cumsum(s$p * s$x)
  n <- length(d$x)
  structure(
    list(
      # Dividing by the last total makes the curve end at exactly 1, 1
      curve = data.frame(cum_pop = c(0, people / people[n]),
                         cum_income = c(0, income / income[n])),
      gini = .gini(s),
      n = n
    ),
    class = "iq_lorenz"
  )
}

#' @export
print.iq_lorenz <- function(x, ...) {
  cli_h1("Lorenz Curve")
  half <- approx(x$curve$cum_pop, x$curve$cum_income, 0.5, ties = "ordered")$y
  cli_bullets(c(
    "*" = "Gini: {.val {round(x$gini, 4)}}",
    "*" = "Income share of the poorest half: {.val {round(100 * half, 1)}}%",
    "*" = "Observations: {.val {x$n}}",
    "i" = "Draw it with {.code plot()}."
  ))
  invisible(x)
}

#' @export
plot.iq_lorenz <- function(x, ...) {
  old_par <- par(mar = c(4.5, 4.5, 3, 1.5), las = 1)
  on.exit(par(old_par))

  settings <- list(xlab = "Cumulative share of people (%)",
                   ylab = "Cumulative share of income (%)",
                   main = "Lorenz curve")
  given <- list(...)
  settings[names(given)] <- given
  do.call(plot, c(list(NULL, xlim = c(0, 100), ylim = c(0, 100),
                       xaxs = "i", yaxs = "i", bty = "l"), settings))
  grid(col = "grey90", lty = 1)

  people <- 100 * x$curve$cum_pop
  income <- 100 * x$curve$cum_income
  polygon(people, income, col = "grey92", border = NA)
  lines(c(0, 100), c(0, 100), lty = 2, col = "grey40")
  lines(people, income, lwd = 2, col = "#1f4e79", xpd = NA)
  legend("topleft", bty = "n", lwd = c(2, 1), lty = c(1, 2),
         col = c("#1f4e79", "grey40"),
         legend = c(paste0("Lorenz curve (Gini ", format(round(x$gini, 3), nsmall = 3), ")"),
                    "Equal incomes"))
  invisible(x)
}
