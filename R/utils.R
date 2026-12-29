# Checks on input, and the weighted quantile and Lorenz curve that several
# functions share. Nothing here is exported.

# Check a set of incomes and its weights, and drop what cannot be used.
#
# `negatives` is "error" or "keep". `zeros` is FALSE for an index that needs
# every income above zero. `hint` says what to do about negative values that are
# refused, and `zero_hint` about zeros.
# Returns the incomes, the weights as shares that add to 1, and `keep`, the
# positions of the rows used, so that a caller can cut a group variable down to
# the same rows. Rows with zero weight stand for nobody and are left out.
.check_data <- function(x, weights = NULL, na.rm = FALSE, negatives = "error",
                        zeros = TRUE, hint = NULL, zero_hint = NULL, missing = NULL,
                        call = caller_env()) {
  .check_flag(na.rm, "na.rm", call = call)
  if (!is.numeric(x)) {
    cli_abort("{.arg x} must be a numeric vector.", call = call)
  }
  if (!is.null(weights)) {
    if (!is.numeric(weights)) {
      cli_abort("{.arg weights} must be a numeric vector.", call = call)
    }
    if (length(weights) != length(x)) {
      cli_abort("{.arg weights} must have the same length as {.arg x}: {length(weights)} and {length(x)}.", call = call)
    }
  }
  # Whole numbers in R cannot go above 2.1 billion, which a sum of weights can
  x <- as.double(x)
  weights <- if (is.null(weights)) rep(1, length(x)) else as.double(weights)

  gone <- is.na(x) | is.na(weights)
  if (!is.null(missing)) gone <- gone | missing
  if (any(gone) && !na.rm) {
    where <- if (anyNA(x)) "x" else if (anyNA(weights)) "weights" else "group"
    cli_abort("{.arg {where}} contains {.val {NA}} values. Set {.code na.rm = TRUE} to remove those rows.", call = call)
  }
  for (v in c("x", "weights")) {
    if (any(is.infinite(get(v)))) {
      cli_abort("{.arg {v}} contains infinite values.", call = call)
    }
  }
  if (any(weights < 0, na.rm = TRUE)) {
    cli_abort("{.arg weights} must not be negative.", call = call)
  }

  keep <- which(!gone & weights > 0)
  if (length(keep) < 2L) {
    cli_abort("{.arg x} needs at least 2 values that are not missing and have a weight above zero.", call = call)
  }
  x <- x[keep]
  weights <- weights[keep]

  if (negatives == "error" && any(x < 0)) {
    cli_abort(c("{.arg x} must not contain negative values.", "i" = hint), call = call)
  }
  if (!zeros && any(x == 0)) {
    cli_abort(c("{.arg x} contains {sum(x == 0)} zero{?s}, and this index needs every value to be above zero.",
                "i" = zero_hint), call = call)
  }

  list(x = x, weights = weights / sum(weights), keep = keep)
}

.check_flag <- function(value, name, call = caller_env()) {
  if (!is.logical(value) || length(value) != 1L || is.na(value)) {
    cli_abort("{.arg {name}} must be {.code TRUE} or {.code FALSE}.", call = call)
  }
}

.check_number <- function(value, name, ok, allowed, call = caller_env()) {
  if (!is.numeric(value) || length(value) != 1L || !is.finite(value) || !ok(value)) {
    cli_abort("{.arg {name}} must be {allowed}.", call = call)
  }
}

.check_negatives <- function(negatives, call = caller_env()) {
  if (identical(negatives, c("error", "keep"))) return("error")
  if (!is.character(negatives) || length(negatives) != 1L ||
      !negatives %in% c("error", "keep")) {
    cli_abort("{.arg negatives} must be {.val error} or {.val keep}.", call = call)
  }
  negatives
}

# The parameter of a generalised entropy index, with its name
.check_index <- function(index, call = caller_env()) {
  if (identical(index, "T")) return(list(alpha = 1, name = "Theil T (GE(1))"))
  if (identical(index, "L")) return(list(alpha = 0, name = "Theil L (GE(0))"))
  if (!is.numeric(index) || length(index) != 1L || !is.finite(index) || index < 0) {
    cli_abort("{.arg index} must be {.val T}, {.val L} or a number of 0 or more.", call = call)
  }
  list(alpha = index, name = paste0("GE(", index, ")"))
}

# Is the mean above zero? Values that cancel out can leave rounding error in
# place of zero, and dividing by that gives a huge index.
.mean_positive <- function(x, p) {
  sum(p * x) > 1e-12 * sum(p * abs(x))
}

# Weighted quantile of sorted values: the inverse of the weighted distribution
# function, with averaging where it is flat at `probs` (type 2 in
# stats::quantile()). Whole number weights then give the same answer as repeated
# rows. Cumulative weights carry rounding error, so comparisons allow for it.
.quantile_sorted <- function(x, p, probs) {
  cum <- cumsum(p)
  cum <- cum / cum[length(cum)]
  n <- length(x)
  i <- pmin(findInterval(probs - 1e-9, cum) + 1L, n)
  flat <- i < n & cum[i] <= probs + 1e-9
  ifelse(flat, (x[i] + x[pmin(i + 1L, n)]) / 2, x[i])
}

# Sort incomes with their weights
.sorted <- function(d) {
  o <- order(d$x)
  list(x = d$x[o], w = d$weights[o])
}

# Set the seed for the duration of the calling function only, and give the
# caller's random numbers back on exit, so that asking for sample data does not
# reset the random numbers of everything that follows.
.local_seed <- function(seed, frame = parent.frame()) {
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  restore <- if (had_seed) {
    old <- get(".Random.seed", envir = globalenv(), inherits = FALSE)
    substitute(
      assign(".Random.seed", value, envir = globalenv()),
      list(value = old)
    )
  } else {
    # No random numbers existed before the call, so leave none behind.
    quote(suppressWarnings(rm(".Random.seed", envir = globalenv())))
  }
  do.call(on.exit, list(restore, add = TRUE, after = FALSE), envir = frame)
  set.seed(seed)
  invisible(NULL)
}
