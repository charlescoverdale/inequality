# Gini coefficient

Computes the Gini coefficient of a set of incomes. It is 0 when everyone
has the same and higher the more unequal incomes are. It equals twice
the area between the Lorenz curve and the line of equality, and half the
average gap between two people's incomes divided by the mean.

## Usage

``` r
iq_gini(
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

An object of class `"iq_gini"`, a list with:

- gini:

  The Gini coefficient, or `NA` if it is undefined.

- gini_corrected:

  The Gini corrected for the size of the sample.

- n:

  Number of rows used.

- se:

  Standard error, from equation 19 of Davidson (2009). With unequal
  weights, from the change in the Gini with each weight: see
  [iq_intervals](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md).

- ci_lower, ci_upper, level:

  The interval and its confidence level.

- has_negatives:

  `TRUE` if `x` has negative values.

`se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.

## Details

With `n` people the highest possible value is `(n - 1) / n`, when one
person has everything, so the Gini of a small sample is a little too
low. `gini_corrected` multiplies it by `n / (n - 1)`, as Davidson (2009)
suggests, and the interval is built around that value. In a sample of
1,000 the two differ by a tenth of one percent. With weights it does the
same job by leaving out the pairs in which a person is compared with
themselves. That step is this package's own: see
[iq_intervals](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md).

Wealth and business income can be negative. With `negatives = "keep"`
the same formula is used and the result can be above 1. When the mean is
zero or below, the Gini has no meaning, and the function returns `NA`
with a warning. The GiniWegNeg package has versions of the Gini made for
negative values.

## References

Davidson, R. (2009). "Reliable inference for the Gini index." *Journal
of Econometrics*, 150(1), 30-40.
[doi:10.1016/j.jeconom.2008.11.004](https://doi.org/10.1016/j.jeconom.2008.11.004)

## Examples

``` r
d <- iq_sample_data("income")
iq_gini(d$income)
#> 
#> ── Gini Coefficient ────────────────────────────────────────────────────────────
#> • Gini: 0.43
#> • Observations: 1000

# With survey weights and a confidence interval
iq_gini(d$income, weights = d$weight, ci = TRUE)
#> 
#> ── Gini Coefficient ────────────────────────────────────────────────────────────
#> • Gini: 0.4237
#> • Corrected for sample size: 0.4242
#> • Observations: 1000
#> • 95% interval: [0.4024, 0.4602]

# Wealth can be negative
wealth <- c(-5000, -1000, 0, 5000, 20000, 80000, 250000)
iq_gini(wealth, negatives = "keep")
#> 
#> ── Gini Coefficient ────────────────────────────────────────────────────────────
#> • Gini: 0.7753
#> • Observations: 7
#> ! Some values are negative, so the Gini can be above 1.
```
