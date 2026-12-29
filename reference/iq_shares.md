# Income shares

Computes the share of total income that goes to each part of the
population, from poorest to richest. By default the parts are the bottom
50%, the next 40% (P50 to P90), the next 9% (P90 to P99) and the top 1%.
The share of the top 10% is the last two added together.

## Usage

``` r
iq_shares(
  x,
  weights = NULL,
  breaks = c(0.5, 0.9, 0.99, 1),
  na.rm = FALSE,
  ci = FALSE,
  R = 1000L,
  level = 0.95,
  negatives = c("error", "keep")
)
```

## Arguments

- x:

  Numeric vector of incomes, one for each person or household.

- weights:

  Optional numeric vector of survey weights: how many people each row
  stands for. Rows with a weight of zero are left out.

- breaks:

  Where to cut the population, as cumulative shares in increasing order,
  ending with 1. Default `c(0.50, 0.90, 0.99, 1.00)`.

- na.rm:

  Remove rows with missing values? Default `FALSE`, which stops if there
  are any.

- ci:

  Compute a confidence interval? Default `FALSE`. See
  [iq_intervals](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md)
  for the method, and for how often the intervals held the true value in
  tests.

- R:

  Number of bootstrap samples, 100 or more. Default `1000`.

- level:

  Confidence level, between 0 and 1. Default `0.95`.

- negatives:

  `"error"` (default) stops if `x` has negative values. `"keep"` allows
  them.

## Value

An object of class `"iq_shares"`, a list with:

- shares:

  A data frame with one row for each part and columns `segment`,
  `pop_share` and `income_share` (both from 0 to 1), and `ci_lower` and
  `ci_upper` if `ci = TRUE`.

- n:

  Number of rows used.

- level:

  The confidence level, or `NULL`.

- has_negatives:

  `TRUE` if `x` has negative values.

## Details

Shares are read off the Lorenz curve, with straight lines between
people. A person at a threshold is split between the two parts, so the
shares always add to 1.

The top 1% of a small sample is a handful of people, and the very rich
are often missing from it, so the share comes out too low and its
interval too narrow. The function warns when a part rests on less than
one person, and with `ci = TRUE` when any part rests on fewer than about
10. Uneven weights count as fewer people.

With `negatives = "keep"`, a part can have a negative share and others
more than 100%. The function warns when values are negative. If total
income is zero or below, shares have no meaning and are `NA`, with a
warning.

## References

Beach, C. M. and Davidson, R. (1983). "Distribution-Free Statistical
Inference with Lorenz Curves and Income Shares." *The Review of Economic
Studies*, 50(4), 723-735.
[doi:10.2307/2297772](https://doi.org/10.2307/2297772)

## Examples

``` r
d <- iq_sample_data("income")
iq_shares(d$income, weights = d$weight)
#> 
#> ── Income Shares ───────────────────────────────────────────────────────────────
#> • Bottom 50%: 21.4% of income (50% of population)
#> • P50-P90: 48% of income (40% of population)
#> • P90-P99: 23.6% of income (9% of population)
#> • Top 1%: 7% of income (1% of population)
#> • Observations: 1000

# Fifths of the population, with confidence intervals
iq_shares(d$income, weights = d$weight, breaks = c(0.2, 0.4, 0.6, 0.8, 1),
          ci = TRUE)
#> 
#> ── Income Shares ───────────────────────────────────────────────────────────────
#> • Bottom 20%: 4.9% of income (20% of population), [4.6, 5.3]
#> • P20-P40: 9.8% of income (20% of population), [9.1, 10.4]
#> • P40-P60: 14.7% of income (20% of population), [13.8, 15.5]
#> • P60-P80: 22.9% of income (20% of population), [21.6, 23.9]
#> • Top 20%: 47.6% of income (20% of population), [45.4, 50.8]
#> • Observations: 1000
#> ℹ 95% intervals in brackets, in percent of income.
```
