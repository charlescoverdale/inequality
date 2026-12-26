# Internal helpers (not exported)

# Validate and prepare inputs shared across all functions.
#
# `negatives` controls how negative values are handled:
#   "error" - abort if any x < 0 (or x <= 0 when require_strictly_positive = TRUE)
#   "keep"  - permit negatives; the caller's formula decides what to do with them
#
# `require_positive` and `require_strictly_positive` are still respected when
# negatives = "error". When negatives = "keep" they are bypassed; the caller is
# responsible for producing sensible output (e.g. NA with a warning) where the
# index is undefined for non-positive support. `can_keep` says whether the
# caller has a `negatives` argument to point the user to.
validate_inputs <- function(x, weights = NULL, na.rm = FALSE,
                            require_positive = FALSE,
                            require_strictly_positive = FALSE,
                            negatives = c("error", "keep"),
                            can_keep = TRUE) {
  negatives <- match.arg(negatives)

  if (!is.numeric(x)) {
    cli_abort("{.arg x} must be a numeric vector.")
  }
  if (length(x) < 2L) {
    cli_abort("{.arg x} must have at least 2 observations.")
  }

  if (!is.null(weights)) {
    if (!is.numeric(weights)) {
      cli_abort("{.arg weights} must be a numeric vector.")
    }
    if (length(weights) != length(x)) {
      cli_abort("{.arg weights} must have the same length as {.arg x}.")
    }
    if (any(weights < 0, na.rm = TRUE)) {
      cli_abort("{.arg weights} must be non-negative.")
    }
  }

  # Handle NAs
  if (na.rm) {
    keep <- !is.na(x)
    if (!is.null(weights)) keep <- keep & !is.na(weights)
    x <- x[keep]
    if (!is.null(weights)) weights <- weights[keep]
  } else {
    if (anyNA(x)) cli_abort("{.arg x} contains {.val NA} values. Set {.code na.rm = TRUE} to remove them.")
    if (!is.null(weights) && anyNA(weights)) {
      cli_abort("{.arg weights} contains {.val NA} values. Set {.code na.rm = TRUE} to remove them.")
    }
  }

  if (length(x) < 2L) {
    cli_abort("Fewer than 2 non-missing observations remain after removing {.val NA}s.")
  }

  if (negatives == "error") {
    if (require_positive && any(x < 0)) {
      hint <- if (can_keep) "Set {.code negatives = \"keep\"} to permit negative values."
      cli_abort(c("{.arg x} must be non-negative for this index.", "i" = hint))
    }
    if (require_strictly_positive && any(x <= 0)) {
      # No negatives = "keep" suggestion here: GE(0), GE(1), and Atkinson with
      # epsilon >= 1 are mathematically undefined for non-positive values, and
      # the wrappers do not expose a `negatives` argument. Direct the user to
      # measures that admit zero or negative support.
      cli_abort(c(
        "{.arg x} must be strictly positive for this index.",
        "i" = "Use {.fun iq_gini}, {.fun iq_sgini}, {.fun iq_kolm}, or {.fun iq_hoover} for distributions containing zero or negative values."
      ))
    }
  }

  # Normalise weights
  if (is.null(weights)) {
    weights <- rep(1 / length(x), length(x))
  } else {
    if (!any(weights > 0)) {
      cli_abort("At least one of {.arg weights} must be above zero.")
    }
    weights <- weights / sum(weights)
  }

  list(x = x, weights = weights)
}

# Is the mean above zero? Values that cancel out can leave rounding error in
# place of zero, and dividing by that gives a huge index.
.mean_positive <- function(x, w) {
  sum(w * x) > 1e-12 * sum(w * abs(x))
}

# Weighted quantile: the inverse of the weighted distribution function, with
# averaging where it is flat at `probs` (type 2 in stats::quantile()). Whole
# number weights then give the same answer as repeated rows.
weighted_quantile <- function(x, weights, probs) {
  keep <- weights > 0
  x <- x[keep]
  ord <- order(x)
  x <- x[ord]
  cum_w <- cumsum(weights[keep][ord])
  cum_w <- cum_w / cum_w[length(cum_w)]
  n <- length(x)

  # Cumulative weights carry rounding error, so allow for it in comparisons
  tol <- 1e-9
  i <- pmin(findInterval(probs - tol, cum_w) + 1L, n)
  at_jump <- i < n & cum_w[i] <= probs + tol
  ifelse(at_jump, (x[i] + x[pmin(i + 1L, n)]) / 2, x[i])
}

# Lorenz curve at population shares `p`, interpolated from the origin. A person
# at a threshold is split between the two sides.
.lorenz_at <- function(x, w, p) {
  keep <- w > 0
  x <- x[keep]
  w <- w[keep]
  ord <- order(x)
  cum_w <- cumsum(w[ord])
  cum_income <- cumsum(w[ord] * x[ord])
  n <- length(x)
  approx(c(0, cum_w / cum_w[n]), c(0, cum_income / cum_income[n]),
         xout = p, rule = 2, ties = "ordered")$y
}

# Weighted fractional rank: the share of people ranked below, plus half of
# those at the same rank. Tied people share their average rank.
.fractional_rank <- function(rank, w) {
  group <- match(rank, sort(unique(rank)))
  group_w <- as.vector(rowsum(w, group))
  (cumsum(group_w) - group_w / 2)[group]
}

# A bootstrap resample: positions drawn with equal probability, and the weights
# of the people drawn. Drawing in proportion to the weights would leave out the
# variation that the weights add. `prob` keeps unweighted draws the same as in
# earlier versions for a given seed. Rows with zero weight stand for nobody.
.resample <- function(w) {
  pos <- which(w > 0)
  n <- length(pos)
  idx <- pos[sample.int(n, size = n, replace = TRUE, prob = rep(1 / n, n))]
  list(idx = idx, w = w[idx] / sum(w[idx]))
}

# Bootstrap confidence interval for any inequality statistic.
#
# stat_fn(x, w) must return a single numeric value. x and w arrive normalised
# (weights sum to 1).
.bootstrap_ci <- function(stat_fn, x, w, R = 1000L, level = 0.95) {
  alpha <- (1 - level) / 2

  vals <- replicate(R, {
    b <- .resample(w)
    stat_fn(x[b$idx], b$w)
  })

  vals <- vals[is.finite(vals)]
  if (length(vals) < 10L) {
    return(list(se = NA_real_, ci_lower = NA_real_, ci_upper = NA_real_,
                level = level, method = "bootstrap"))
  }

  list(
    se = sd(vals),
    ci_lower = unname(quantile(vals, alpha)),
    ci_upper = unname(quantile(vals, 1 - alpha)),
    level = level,
    method = "bootstrap"
  )
}

# Set the RNG seed for the duration of the calling function only, restoring the
# caller's .Random.seed on exit. A package should not leave the global random
# stream altered as a side effect of being called: someone who calls
# iq_sample_data() to get a demonstration data frame should not find every
# subsequent random draw in their session silently reseeded.
#
# Touching globalenv() is deliberate and unavoidable: .Random.seed lives there
# by definition. This preserves the caller's state rather than adding to it,
# which is the opposite of the pattern CRAN objects to.
.local_seed <- function(seed, frame = parent.frame()) {
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  restore <- if (had_seed) {
    old <- get(".Random.seed", envir = globalenv(), inherits = FALSE)
    substitute(
      assign(".Random.seed", value, envir = globalenv()),
      list(value = old)
    )
  } else {
    # No stream existed before the call, so leave none behind.
    quote(suppressWarnings(rm(".Random.seed", envir = globalenv())))
  }
  do.call(on.exit, list(restore, add = TRUE, after = FALSE), envir = frame)
  set.seed(seed)
  invisible(NULL)
}
