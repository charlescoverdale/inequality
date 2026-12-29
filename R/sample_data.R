#' Made-up incomes for examples
#'
#' Returns 1,000 invented incomes with survey weights, to try the functions on.
#'
#' The weights are the number of people each row stands for. As in many real
#' surveys, richer people are less likely to answer, so those who do stand for
#' more people. Leaving the weights out therefore overstates poverty: 23.5% of the
#' `"income"` rows are below 20,000, but only 18.1% of the people they stand for.
#'
#' The same data come back every time, under R's default random number generator.
#' Your own random numbers are left as they were.
#'
#' @param type `"income"` (the default) or `"grouped"`.
#'
#' @return A data frame with 1,000 rows. `"income"` has columns `income` and
#'   `weight`, with a median income of about 36,000 and a mean of about 49,000.
#'   `"grouped"` also has `group`: A, B or C, with different average incomes.
#'
#' @export
#' @examples
#' head(iq_sample_data("income"))
#' head(iq_sample_data("grouped"))
iq_sample_data <- function(type = c("income", "grouped")) {
  if (identical(type, c("income", "grouped"))) type <- "income"
  if (!is.character(type) || length(type) != 1L || !type %in% c("income", "grouped")) {
    cli_abort("{.arg type} must be {.val income} or {.val grouped}.")
  }
  .local_seed(42L)

  if (type == "income") {
    d <- data.frame(income = round(rlnorm(1000L, meanlog = 10.5, sdlog = 0.8), 2))
  } else {
    d <- data.frame(
      income = round(c(rlnorm(400L, meanlog = 10.2, sdlog = 0.6),
                       rlnorm(350L, meanlog = 10.5, sdlog = 0.7),
                       rlnorm(250L, meanlog = 11.0, sdlog = 0.9)), 2),
      group = rep(c("A", "B", "C"), c(400L, 350L, 250L)),
      stringsAsFactors = FALSE
    )
  }
  # The chance of answering falls from about 1 in 1,000 to 1 in 2,000
  chance <- (1 - 0.5 * rank(d$income) / 1000) * runif(1000L, 0.8, 1.2)
  d$weight <- round(1000 / chance)
  d
}
