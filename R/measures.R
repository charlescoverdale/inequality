# The measures, each with the terms its standard error comes from.
#
# Every measure takes a sample made by .sample() and returns `value` and `terms`.
# `terms` holds one number for each row: how far that row moves the measure, up
# to a constant (its influence function). To first order the error in the measure
# is the weighted mean of the terms, so the standard error follows from how much
# the terms vary. One function, .se(), does that step for all of them.

# Sorted incomes `x`; `p`, the share of the population each row stands for;
# `own`, the share of one person; `v`, the squared shares that variances need;
# `positive`, whether the mean is above zero, which most measures need.
# `count` is how often each row was drawn, for a bootstrap sample.
.sample <- function(x, w, count = NULL) {
  if (is.null(count)) {
    own <- w / sum(w)
    return(list(x = x, p = own, own = own, v = own^2, positive = .mean_positive(x, own)))
  }
  drawn <- count > 0
  count <- count[drawn]
  w <- w[drawn]
  own <- w / sum(count * w)
  x <- x[drawn]
  p <- count * own
  list(x = x, p = p, own = own, v = count * own^2, positive = .mean_positive(x, p))
}

.se <- function(s, terms) {
  gap <- terms - sum(s$p * terms)
  se <- sqrt(sum(s$v * gap^2))
  # The same number for everyone, apart from rounding
  if (!is.finite(se) || se <= 1e-12 * max(abs(terms))) 0 else se
}

.undefined <- list(value = NA_real_, terms = NA_real_)

.gini <- function(s) {
  if (!s$positive) return(NA_real_)
  px <- s$p * s$x
  2 * sum(px * (cumsum(s$p) - s$p / 2)) / sum(px) - 1
}

# Davidson (2009). The corrected Gini is n / (n - 1) times the usual one; with
# weights, the same argument gives 1 / (1 - sum of the squared shares), because
# those are the pairs in which a person is compared with themselves. The terms
# are the paper's equation (18), and .se() then gives equation (19).
.gini_corrected <- function(s) {
  if (!s$positive) return(.undefined)
  px <- s$p * s$x
  mu <- sum(px)
  below <- cumsum(s$p) - s$p
  income_below <- cumsum(px) - px
  gini <- (2 * sum(px * (below + s$p / 2)) / mu - 1) / (1 - sum(s$v))
  terms <- -(gini + 1) * s$x + 2 * (s$x * below - income_below) - s$x * s$own
  list(value = gini, terms = terms / mu)
}

.entropy <- function(alpha) {
  # The general formula divides by alpha * (alpha - 1)
  if (abs(alpha) < 1e-7) alpha <- 0
  if (abs(alpha - 1) < 1e-7) alpha <- 1
  function(s) {
    if (!any(s$x > 0) || (alpha == 0 && any(s$x == 0))) return(.undefined)
    r <- s$x / sum(s$p * s$x)
    if (alpha == 0) {
      return(list(value = -sum(s$p * log(r)), terms = r - log(r)))
    }
    if (alpha == 1) {
      rlogr <- r * log(r)
      rlogr[r == 0] <- 0
      value <- sum(s$p * rlogr)
      return(list(value = value, terms = rlogr - (value + 1) * r))
    }
    k <- alpha * (alpha - 1)
    list(value = sum(s$p * (r^alpha - 1)) / k,
         terms = (r^alpha - alpha * sum(s$p * r^alpha) * r) / k)
  }
}

# Worked in logs: x^(1 - epsilon) is too small to store when epsilon is large
.log_ede <- function(x, p, epsilon) {
  if (abs(epsilon - 1) < 1e-7) return(sum(p * log(x)))
  a <- (1 - epsilon) * log(x)
  top <- max(a)
  (top + log(sum(p * exp(a - top)))) / (1 - epsilon)
}

.atkinson <- function(epsilon) {
  function(s) {
    if (!any(s$x > 0) || (epsilon > 1 - 1e-7 && any(s$x == 0))) return(.undefined)
    mu <- sum(s$p * s$x)
    log_ede <- .log_ede(s$x, s$p, epsilon)
    ratio <- exp(log_ede) / mu
    pull <- if (abs(epsilon - 1) < 1e-7) log(s$x) else
      exp((1 - epsilon) * (log(s$x) - log_ede)) / (1 - epsilon)
    list(value = 1 - ratio, terms = ratio * (s$x / mu - pull))
  }
}

# Total income of the poorest share `prob` of people, per head of population, a
# person at the threshold being split, with its terms (Beach and Davidson 1983)
.poorest <- function(s, prob) {
  if (prob >= 1) return(list(value = sum(s$p * s$x), terms = s$x))
  if (prob <= 0) return(list(value = 0, terms = 0 * s$x))
  cum <- cumsum(s$p)
  i <- min(findInterval(prob - 1e-9, cum) + 1L, length(cum))
  q <- s$x[i]
  list(value = sum((s$p * s$x)[seq_len(i)]) - (cum[i] - prob) * q,
       terms = (s$x - q) * (s$x <= q))
}

.ratio <- function(top, bottom) {
  value <- top$value / bottom$value
  list(value = value, terms = (top$terms - value * bottom$terms) / bottom$value)
}

.share <- function(from, to) {
  function(s) {
    if (!s$positive) return(.undefined)
    a <- .poorest(s, from)
    b <- .poorest(s, to)
    .ratio(list(value = b$value - a$value, terms = b$terms - a$terms), .poorest(s, 1))
  }
}

.palma <- function(s) {
  if (!s$positive) return(.undefined)
  poor <- .poorest(s, 0.4)
  if (poor$value <= 0) return(.undefined)
  most <- .poorest(s, 0.9)
  all <- .poorest(s, 1)
  .ratio(list(value = all$value - most$value, terms = all$terms - most$terms), poor)
}

.hoover <- function(s) {
  if (!s$positive) return(.undefined)
  mu <- sum(s$p * s$x)
  below <- s$x < mu
  short <- (mu - s$x) * below
  .ratio(list(value = sum(s$p * short), terms = short + sum(s$p[below]) * s$x),
         list(value = mu, terms = s$x))
}

# Foster, Greer and Thorbecke (1984): the mean of the gaps to the power 0, 1 or 2
.fgt <- function(line, power) {
  function(s) {
    terms <- (s$x < line) * (1 - s$x / line)^power
    list(value = sum(s$p * terms), terms = terms)
  }
}

# The ratio of two percentiles. It has no `terms`: its standard error would need
# the density of incomes at each percentile.
.percentiles <- function(probs) {
  function(s) .quantile_sorted(s$x, s$p, probs)
}
.percentile_ratio <- function(probs) {
  function(s) {
    q <- .quantile_sorted(s$x, s$p, probs)
    if (q[1L] <= 0) NA_real_ else q[2L] / q[1L]
  }
}
