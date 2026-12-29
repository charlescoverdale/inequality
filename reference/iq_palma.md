# Palma ratio

Computes the Palma ratio: the income share of the richest 10% divided by
that of the poorest 40%. A ratio of 2 means that the top tenth receives
twice as much as the bottom four tenths. When everyone has the same it
is 0.25.

## Usage

``` r
iq_palma(
  x,
  weights = NULL,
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

An object of class `"iq_palma"`, a list with:

- palma:

  The Palma ratio, or `NA` if it is undefined.

- top10_share, bottom40_share:

  The two income shares, from 0 to 1.

- n:

  Number of rows used.

- se:

  Standard error.

- ci_lower, ci_upper, level:

  The interval and its confidence level.

`se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.

## Details

Palma (2011) used this ratio to compare countries, and found that the
half of the population in between tends to get about half of national
income, so that countries differ mainly in how the rest is split between
the top and the bottom. Cobham and Sumner (2013) named the ratio after
Palma and make the case for it as a measure for policy.

If the poorest 40% have no income between them, or a negative one, the
ratio has no meaning and the function returns `NA` with a warning.

## References

Palma, J. G. (2011). "Homogeneous Middles vs. Heterogeneous Tails, and
the End of the 'Inverted-U': It's All About the Share of the Rich."
*Development and Change*, 42(1), 87-153.
[doi:10.1111/j.1467-7660.2011.01694.x](https://doi.org/10.1111/j.1467-7660.2011.01694.x)

Cobham, A. and Sumner, A. (2013). "Is It All About the Tails? The Palma
Measure of Income Inequality." *SSRN Electronic Journal*.
[doi:10.2139/ssrn.2366974](https://doi.org/10.2139/ssrn.2366974)

## Examples

``` r
d <- iq_sample_data("income")
iq_palma(d$income)
#> 
#> ── Palma Ratio ─────────────────────────────────────────────────────────────────
#> • Palma ratio: 2.1528
#> • Top 10% share: 31.5%
#> • Bottom 40% share: 14.6%
#> • Observations: 1000

# With survey weights and a confidence interval
iq_palma(d$income, weights = d$weight, ci = TRUE)
#> 
#> ── Palma Ratio ─────────────────────────────────────────────────────────────────
#> • Palma ratio: 2.0767
#> • Top 10% share: 30.6%
#> • Bottom 40% share: 14.7%
#> • Observations: 1000
#> • 95% interval: [1.835, 2.4637]
```
