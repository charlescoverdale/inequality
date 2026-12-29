# Percentile ratio

Divides the income at one percentile by the income at another. P90/P10
is the most common: the income that 90% of people fall below, over the
income that 10% fall below. P80/P20 and P50/P10 are also used.

## Usage

``` r
iq_percentile_ratio(
  x,
  weights = NULL,
  upper = 90,
  lower = 10,
  na.rm = FALSE,
  ci = FALSE,
  R = 1000L,
  level = 0.95
)
```

## Arguments

- x:

  Numeric vector of incomes, one for each person or household.

- weights:

  Optional numeric vector of survey weights: how many people each row
  stands for. Rows with a weight of zero are left out.

- upper, lower:

  The two percentiles, from 0 to 100. Defaults `90` and `10`.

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

## Value

An object of class `"iq_percentile_ratio"`, a list with:

- ratio:

  The ratio, or `NA` if it is undefined.

- upper_value, lower_value:

  The incomes at the two percentiles.

- upper, lower:

  The percentiles used.

- n:

  Number of rows used.

- se:

  Standard error, from the bootstrap.

- ci_lower, ci_upper, level:

  The interval and its confidence level.

`se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.

## Details

A percentile is the first income at which that share of the people has
been counted. If the count lands exactly between two people, their
incomes are averaged (type 2 in
[`stats::quantile()`](https://rdrr.io/r/stats/quantile.html), whose
default is type 7). A weight of 3 gives the same answer as three
identical rows.

If the lower percentile is zero or negative, the ratio has no meaning
and the function returns `NA` with a warning.

The interval cannot go past the highest or lowest income in the data, so
it needs people beyond both percentiles: about 3 for a 95% interval and
5 for a 99% one. In a sample of 200 there are 2 above P99. The function
warns when there are too few.

## Examples

``` r
d <- iq_sample_data("income")
iq_percentile_ratio(d$income)
#> 
#> ── Percentile Ratio (P90/P10) ──────────────────────────────────────────────────
#> • Ratio: 7.83
#> • P90: 101525.23
#> • P10: 12973.82
#> • Observations: 1000

# P80/P20, with survey weights and a confidence interval
iq_percentile_ratio(d$income, weights = d$weight, upper = 80, lower = 20,
                    ci = TRUE)
#> 
#> ── Percentile Ratio (P80/P20) ──────────────────────────────────────────────────
#> • Ratio: 3.82
#> • P80: 81919.99
#> • P20: 21463.86
#> • Observations: 1000
#> • 95% interval: [3.5, 4.23]
```
