#' Concentration index
#'
#' Computes the concentration index, which measures inequality in a health
#' (or other) variable across the income distribution. Unlike the Gini
#' coefficient, the ranking variable and the outcome variable are different.
#'
#' A positive value indicates the outcome is concentrated among the better-off;
#' a negative value indicates concentration among the worse-off. Units with the
#' same `rank` share their weighted average rank, so the order of the rows does
#' not matter. The standard index is undefined, and `NA`, when `x` has a mean of
#' zero.
#'
#' For bounded variables (e.g. binary health indicators), the standard
#' concentration index has bounds that depend on the mean. Two corrections
#' are available:
#' - `correction = "erreygers"`: the Erreygers (2009) corrected index,
#'   `E = 4 * mu / (b - a) * C`, which has fixed bounds of -1 to 1.
#' - `correction = "wagstaff"`: the Wagstaff (2005) normalised index,
#'   `W = C * mu * (b - a) / ((b - mu) * (mu - a))`, which is the standard
#'   normalisation in much of the health-economics literature. With a lower
#'   bound of zero it reduces to `C / (1 - mu / b)`.
#'
#' Here `mu` is the mean of `x`, and `a` and `b` are its lower and upper
#' `bounds`.
#'
#' @param x Numeric vector of outcome values (e.g. health expenditure).
#' @param rank Numeric vector of ranking values (e.g. income). Must be the
#'   same length as `x`.
#' @param weights Optional numeric vector of survey weights.
#' @param correction Character. `"none"` (default) for the standard index;
#'   `"erreygers"` for the Erreygers (2009) bounded-variable correction;
#'   `"wagstaff"` for the Wagstaff (2005) normalised index.
#' @param bounds Numeric vector of length 2 giving the lower and upper bounds
#'   of `x`. Used by both corrections, which stop if any `x` lies outside them.
#'   Default `c(0, 1)` (suitable for binary or proportion variables).
#' @param na.rm Logical. Remove `NA` values? Default `FALSE`.
#' @param ci Logical. Compute bootstrap confidence intervals? Default `FALSE`. People are
#'   resampled with equal probability and keep their weight, so `weights` are
#'   treated as sampling weights. Strata and clusters are not accounted for.
#' @param R Integer. Number of bootstrap replicates. Default `1000`.
#' @param level Numeric. Confidence level. Default `0.95`.
#'
#' @return An S3 object of class `"iq_concentration"` with elements:
#' \describe{
#'   \item{value}{Numeric. The concentration index.}
#'   \item{correction}{Character. The correction applied.}
#'   \item{n}{Integer. Number of observations.}
#'   \item{se, ci_lower, ci_upper, level}{Bootstrap CI fields, `NULL` unless
#'     `ci = TRUE`.}
#' }
#'
#' @references
#' Wagstaff, A., Paci, P. and van Doorslaer, E. (1991). "On the Measurement
#' of Inequalities in Health." \emph{Social Science and Medicine}, 33(5),
#' 545--557.
#'
#' Erreygers, G. (2009). "Correcting the Concentration Index."
#' \emph{Journal of Health Economics}, 28(2), 504--515.
#'
#' Wagstaff, A. (2005). "The Bounds of the Concentration Index when the
#' Variable of Interest is Binary, with an Application to Immunization
#' Inequality." \emph{Health Economics}, 14(4), 429--432.
#'
#' @export
#' @examples
#' set.seed(1)
#' income <- rlnorm(200, 10, 0.8)
#' health_exp <- income * 0.05 + rnorm(200, 500, 100)
#' iq_concentration(health_exp, rank = income)
#'
#' # With bootstrap CIs
#' iq_concentration(health_exp, rank = income, ci = TRUE, R = 200)
#'
#' # Binary outcome with Erreygers correction
#' sick <- as.numeric(income < median(income)) + rbinom(200, 1, 0.1)
#' sick <- pmin(sick, 1)
#' iq_concentration(sick, rank = income, correction = "erreygers")
iq_concentration <- function(x, rank, weights = NULL,
                             correction = c("none", "erreygers", "wagstaff"),
                             bounds = c(0, 1), na.rm = FALSE,
                             ci = FALSE, R = 1000L, level = 0.95) {
  correction <- match.arg(correction)

  if (!is.numeric(rank)) {
    cli_abort("{.arg rank} must be a numeric vector.")
  }
  if (length(rank) != length(x)) {
    cli_abort("{.arg rank} must have the same length as {.arg x}.")
  }

  if (na.rm) {
    keep <- !is.na(x) & !is.na(rank)
    if (!is.null(weights)) keep <- keep & !is.na(weights)
    x <- x[keep]
    rank <- rank[keep]
    if (!is.null(weights)) weights <- weights[keep]
  } else {
    if (anyNA(rank)) cli_abort("{.arg rank} contains {.val NA} values.")
  }

  v <- validate_inputs(x, weights, na.rm = FALSE)
  x <- v$x
  w <- v$weights

  if (correction %in% c("erreygers", "wagstaff")) {
    a <- bounds[1L]
    b <- bounds[2L]
    if (b <= a) cli_abort("{.arg bounds} must have bounds[2] > bounds[1].")
    # Allow for rounding error in scores that were rescaled to the bounds
    slack <- 1e-9 * (b - a)
    n_out <- sum(x < a - slack | x > b + slack)
    if (n_out > 0) {
      cli_abort(c(
        "{.arg x} must lie within {.arg bounds} for this correction.",
        "x" = "{n_out} value{?s} outside {a} to {b}.",
        "i" = "Set {.arg bounds} to the lowest and highest values {.arg x} can take."
      ))
    }
  }

  stat_fn <- function(x_b, w_b, rank_b) {
    .concentration_weighted(x_b, w_b, rank_b, correction, bounds)
  }

  ci_val <- stat_fn(x, w, rank)
  if (is.na(ci_val)) {
    why <- if (correction == "wagstaff") "The mean of {.arg x} equals one of the {.arg bounds}"
           else "The mean of {.arg x} is zero"
    cli::cli_warn(paste0(why, "; the concentration index is undefined. Returning {.val NA}."))
  }

  ci_block <- list(se = NULL, ci_lower = NULL, ci_upper = NULL, level = NULL)
  if (ci) {
    alpha_lvl <- (1 - level) / 2
    vals <- replicate(R, {
      b <- .resample(w)
      stat_fn(x[b$idx], b$w, rank[b$idx])
    })
    vals <- vals[is.finite(vals)]
    if (length(vals) >= 10L) {
      ci_block <- list(se = sd(vals),
                       ci_lower = unname(quantile(vals, alpha_lvl)),
                       ci_upper = unname(quantile(vals, 1 - alpha_lvl)),
                       level = level)
    } else {
      ci_block <- list(se = NA_real_, ci_lower = NA_real_, ci_upper = NA_real_,
                       level = level)
    }
  }

  structure(list(value = ci_val, correction = correction, n = length(x),
                 se = ci_block$se,
                 ci_lower = ci_block$ci_lower,
                 ci_upper = ci_block$ci_upper,
                 level = if (ci) level else NULL),
            class = "iq_concentration")
}

#' @noRd
.concentration_weighted <- function(x, w, rank, correction, bounds) {
  mu <- sum(w * x)
  # The mean times the index. The corrections need only this, so they do not
  # divide by the mean.
  mu_c <- 2 * sum(w * x * .fractional_rank(rank, w)) - mu
  a <- bounds[1L]
  b <- bounds[2L]
  if (correction == "erreygers") {
    return(4 * mu_c / (b - a))
  }
  denom <- if (correction == "wagstaff") (b - mu) * (mu - a) / (b - a) else mu
  # A zero denominator can come out as rounding error
  if (abs(denom) <= 1e-12 * sum(w * abs(x))) return(NA_real_)
  mu_c / denom
}

#' @export
print.iq_concentration <- function(x, ...) {
  label <- switch(x$correction,
    erreygers = "Concentration Index (Erreygers)",
    wagstaff  = "Concentration Index (Wagstaff)",
    "Concentration Index"
  )
  cli_h1("{label}")
  cli_bullets(c(
    "*" = "Value: {.val {round(x$value, 4)}}",
    "*" = "Observations: {.val {x$n}}"
  ))
  if (!is.null(x$ci_lower)) {
    cli_bullets(c(
      "*" = "Bootstrap {round(x$level * 100, 2)}% CI: [{.val {round(x$ci_lower, 4)}}, {.val {round(x$ci_upper, 4)}}]"
    ))
  }
  invisible(x)
}
