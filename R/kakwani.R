#' Kakwani progressivity index
#'
#' Measures the progressivity of a tax or transfer system. A positive value
#' indicates progressivity (the rich pay a larger share than their income
#' share); a negative value indicates regressivity. Zero means proportional.
#'
#' The Kakwani index equals the concentration coefficient of the tax minus
#' the pre-tax Gini coefficient: K = C_T - G_pre.
#'
#' The Reynolds-Smolensky index is the pre-tax Gini minus the concentration
#' coefficient of post-tax income, ranked by pre-tax income:
#' RS = G_pre - C_post = t K / (1 - t), where t is the average tax rate. The
#' redistributive effect is the pre-tax Gini minus the post-tax Gini, with
#' post-tax income ranked by itself. The two differ by the Atkinson-Plotnick
#' reranking term, G_post - C_post, which is zero when the tax leaves the
#' income ranking unchanged and positive otherwise:
#' redistributive effect = RS - reranking.
#'
#' Households with the same pre-tax income share their weighted average rank, so
#' the order of the rows does not matter.
#'
#' The post-tax Gini is computed on `pre_tax - tax` directly. Households
#' whose post-tax income is negative are kept as-is, so the post-tax Gini
#' may exceed 1 in distributions with extreme tax burdens. Pass
#' `negatives = "error"` to abort on negative pre-tax incomes.
#'
#' @param pre_tax Numeric vector of pre-tax incomes (non-negative by default).
#' @param tax Numeric vector of tax payments (same length as `pre_tax`).
#'   Positive values are taxes paid; negative values are transfers received.
#' @param weights Optional numeric vector of survey weights.
#' @param na.rm Logical. Remove `NA` values? Default `FALSE`.
#' @param ci Logical. Compute bootstrap confidence intervals on the
#'   Kakwani index, the Reynolds-Smolensky index and the redistributive
#'   effect? Default `FALSE`. People are
#'   resampled with equal probability and keep their weight, so `weights` are
#'   treated as sampling weights. Strata and clusters are not accounted for.
#' @param R Integer. Number of bootstrap replicates. Default `1000`.
#' @param level Numeric. Confidence level. Default `0.95`.
#' @param negatives Character. `"error"` (default) aborts on negative
#'   pre-tax incomes; `"keep"` permits them.
#'
#' @return An S3 object of class `"iq_kakwani"` with elements:
#' \describe{
#'   \item{kakwani}{Numeric. The Kakwani index (-1 to 1).}
#'   \item{gini_pre}{Numeric. The pre-tax Gini coefficient.}
#'   \item{concentration_tax}{Numeric. The concentration coefficient of taxes.}
#'   \item{reynolds_smolensky}{Numeric. The Reynolds-Smolensky index: pre-tax
#'     Gini minus the concentration coefficient of post-tax income ranked by
#'     pre-tax income.}
#'   \item{redistributive_effect}{Numeric. Pre-tax Gini minus post-tax Gini.}
#'   \item{reranking}{Numeric. The Atkinson-Plotnick reranking term: post-tax
#'     Gini minus the concentration coefficient of post-tax income ranked by
#'     pre-tax income.}
#'   \item{concentration_post}{Numeric. The concentration coefficient of
#'     post-tax income ranked by pre-tax income.}
#'   \item{gini_post}{Numeric. The post-tax Gini coefficient.}
#'   \item{avg_tax_rate}{Numeric. Average effective tax rate.}
#'   \item{n}{Integer. Number of observations.}
#'   \item{kakwani_ci, rs_ci, re_ci}{Lists with `lower` and `upper` (or
#'     `NULL`) for the Kakwani index, the Reynolds-Smolensky index and the
#'     redistributive effect.}
#' }
#'
#' @references
#' Kakwani, N. C. (1977). "Measurement of Tax Progressivity: An
#' International Comparison." \emph{The Economic Journal}, 87(345), 71--80.
#'
#' Reynolds, M. and Smolensky, E. (1977). \emph{Public Expenditures, Taxes,
#' and the Distribution of Income}. New York: Academic Press.
#'
#' Lambert, P. J. (2001). \emph{The Distribution and Redistribution of
#' Income}, 3rd edition. Manchester: Manchester University Press.
#'
#' @export
#' @examples
#' set.seed(1)
#' pre <- iq_sample_data("income")$income
#' # Progressive tax: higher rate for higher incomes
#' tax <- pre * (0.10 + 0.15 * (pre / max(pre)))
#' iq_kakwani(pre, tax)
#'
#' # With bootstrap CIs
#' iq_kakwani(pre, tax, ci = TRUE, R = 200)
iq_kakwani <- function(pre_tax, tax, weights = NULL, na.rm = FALSE,
                       ci = FALSE, R = 1000L, level = 0.95,
                       negatives = c("error", "keep")) {
  if (length(pre_tax) != length(tax)) {
    cli_abort("{.arg pre_tax} and {.arg tax} must have the same length.")
  }
  if (!is.numeric(tax)) {
    cli_abort("{.arg tax} must be a numeric vector.")
  }
  negatives <- match.arg(negatives)

  # Filter NAs jointly across pre_tax, tax, weights
  if (na.rm) {
    keep <- !is.na(pre_tax) & !is.na(tax)
    if (!is.null(weights)) keep <- keep & !is.na(weights)
    pre_tax <- pre_tax[keep]
    tax <- tax[keep]
    if (!is.null(weights)) weights <- weights[keep]
  } else {
    if (anyNA(tax)) {
      cli_abort("{.arg tax} contains {.val NA} values. Set {.code na.rm = TRUE} to remove them.")
    }
  }

  v <- validate_inputs(pre_tax, weights, na.rm = FALSE,
                       require_positive = TRUE, negatives = negatives)
  pre <- v$x
  w <- v$weights
  # Re-align tax to whatever validate_inputs may have done. Since na.rm was
  # applied above and validate_inputs is called with na.rm = FALSE, no further
  # filtering happens here.

  res <- .kakwani_components(pre, tax, w)
  if (is.na(res$kakwani)) {
    cli::cli_warn("Total tax or total pre-tax income is zero; the Kakwani index is undefined. Returning {.val NA}.")
  }
  if (is.na(res$reynolds_smolensky)) {
    cli::cli_warn("Mean pre-tax or post-tax income is zero or below; the Reynolds-Smolensky index and reranking are undefined. Returning {.val NA}.")
  }

  ci_block <- list(kakwani = NULL, rs = NULL, re = NULL)
  if (ci) {
    alpha_lvl <- (1 - level) / 2
    boot <- replicate(R, {
      b <- .resample(w)
      r <- .kakwani_components(pre[b$idx], tax[b$idx], b$w)
      c(r$kakwani, r$reynolds_smolensky, r$redistributive_effect)
    })
    pct_ci <- function(vals) {
      vals <- vals[is.finite(vals)]
      if (length(vals) < 10L) return(NULL)
      list(lower = unname(quantile(vals, alpha_lvl)),
           upper = unname(quantile(vals, 1 - alpha_lvl)))
    }
    ci_block$kakwani <- pct_ci(boot[1, ])
    ci_block$rs <- pct_ci(boot[2, ])
    ci_block$re <- pct_ci(boot[3, ])
  }

  structure(
    list(kakwani = res$kakwani, gini_pre = res$gini_pre,
         concentration_tax = res$concentration_tax,
         reynolds_smolensky = res$reynolds_smolensky,
         redistributive_effect = res$redistributive_effect,
         reranking = res$reranking,
         concentration_post = res$concentration_post,
         gini_post = res$gini_post,
         avg_tax_rate = res$avg_tax_rate,
         n = length(pre),
         kakwani_ci = ci_block$kakwani,
         rs_ci = ci_block$rs,
         re_ci = ci_block$re,
         level = if (ci) level else NULL),
    class = "iq_kakwani"
  )
}

#' @noRd
.kakwani_components <- function(pre, tax, w) {
  w <- w / sum(w)
  post <- pre - tax
  gini_pre <- .gini_weighted(pre, w)
  # Use the raw post-tax income, not abs(post). For households pushed below
  # zero, the post-tax Gini is computed honestly via the weighted formula and
  # may exceed 1.
  gini_post <- .gini_weighted(post, w)

  # Concentration coefficients of tax and of post-tax income, both ranked by
  # pre-tax income. Households with the same pre-tax income can pay different
  # tax, so they share one rank.
  conc <- function(v) .concentration_weighted(v, w, pre, "none", c(0, 1))
  mu_tax <- sum(w * tax)
  conc_tax <- conc(tax)
  # Post-tax income with a non-positive mean has no meaningful concentration
  # coefficient, so the Reynolds-Smolensky index and reranking are undefined.
  conc_post <- if (.mean_positive(post, w)) conc(post) else NA_real_

  list(
    kakwani = conc_tax - gini_pre,
    gini_pre = gini_pre,
    concentration_tax = conc_tax,
    reynolds_smolensky = gini_pre - conc_post,
    redistributive_effect = gini_pre - gini_post,
    reranking = gini_post - conc_post,
    concentration_post = conc_post,
    gini_post = gini_post,
    avg_tax_rate = mu_tax / sum(w * pre)
  )
}

#' @export
print.iq_kakwani <- function(x, ...) {
  prog <- if (is.na(x$kakwani)) "Undefined" else if (x$kakwani > 0.01) "Progressive" else if (x$kakwani < -0.01) "Regressive" else "Proportional"
  cli_h1("Fiscal Progressivity ({prog})")
  cli_bullets(c(
    "*" = "Kakwani index: {.val {round(x$kakwani, 4)}}",
    "*" = "Reynolds-Smolensky index: {.val {round(x$reynolds_smolensky, 4)}}",
    "*" = "Redistributive effect: {.val {round(x$redistributive_effect, 4)}} (reranking {.val {round(x$reranking, 4)}})",
    "*" = "Pre-tax Gini: {.val {round(x$gini_pre, 4)}}",
    "*" = "Post-tax Gini: {.val {round(x$gini_post, 4)}}",
    "*" = "Tax concentration coefficient: {.val {round(x$concentration_tax, 4)}}",
    "*" = "Average tax rate: {.val {round(x$avg_tax_rate * 100, 1)}}%",
    "*" = "Observations: {.val {x$n}}"
  ))
  ci_line <- function(label, b) {
    if (is.null(b)) return(NULL)
    paste0(label, ": [", round(b$lower, 4), ", ", round(b$upper, 4), "]")
  }
  ci_lines <- c(ci_line("Kakwani", x$kakwani_ci),
                ci_line("Reynolds-Smolensky", x$rs_ci),
                ci_line("Redistributive effect", x$re_ci))
  if (length(ci_lines)) {
    cli_bullets(c("*" = "Bootstrap {round(x$level * 100, 2)}% CIs:"))
    for (line in ci_lines) cli_bullets(c(" " = "{line}"))
  }
  invisible(x)
}
