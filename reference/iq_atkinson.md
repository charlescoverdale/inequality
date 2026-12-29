# Atkinson index

Computes the Atkinson index: the share of total income that a society
could give up and be just as well off, if what is left were shared
equally. It runs from 0 (equality) to 1.

## Usage

``` r
iq_atkinson(
  x,
  weights = NULL,
  epsilon = 0.5,
  na.rm = FALSE,
  ci = FALSE,
  R = 1000L,
  level = 0.95
)
```

## Arguments

- x:

  Numeric vector of incomes, one for each person or household. Zeros are
  allowed when `epsilon` is below 1.

- weights:

  Optional numeric vector of survey weights: how many people each row
  stands for. Rows with a weight of zero are left out.

- epsilon:

  Aversion to inequality, a number above 0. Default `0.5`.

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

An object of class `"iq_atkinson"`, a list with:

- value:

  The index.

- epsilon:

  The epsilon used.

- ede:

  The equally distributed equivalent income: the income that, if
  everyone had it, would leave society as well off as now.

- mean_income:

  The mean income.

- n:

  Number of rows used.

- se:

  Standard error.

- ci_lower, ci_upper, level:

  The interval and its confidence level.

`se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.

## Details

`epsilon` says how much the society dislikes inequality. A higher value
gives more weight to people at the bottom. The choice is a value
judgement, so it is good practice to show results for more than one.

Zeros are allowed when `epsilon` is below 1. From 1 upwards a single
zero would set the index to 1 whatever everyone else has, so the
function stops. Negative incomes are not accepted.

At a high `epsilon` the index rests on a few of the lowest incomes, and
most samples hold too few of them. The value from a sample is then
usually too low and its interval too narrow, even with thousands of
people. How high is too high depends on how common very low incomes are.
Where few people have next to nothing, it went wrong somewhere between 2
and 4 in tests. Where many do, the interval already fails at 2, and in
the worst cases at 1.75. With `ci = TRUE` the function warns when very
low incomes in `x` are too common for the `epsilon` you chose, and
always above 2. See
[iq_intervals](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md).

## References

Atkinson, A. B. (1970). "On the measurement of inequality." *Journal of
Economic Theory*, 2(3), 244-263.
[doi:10.1016/0022-0531(70)90039-6](https://doi.org/10.1016/0022-0531%2870%2990039-6)

## Examples

``` r
d <- iq_sample_data("income")

# A little and a lot of aversion to inequality
iq_atkinson(d$income, epsilon = 0.5)
#> 
#> ── Atkinson Index ──────────────────────────────────────────────────────────────
#> • Value: 0.1506
#> • Epsilon: 0.5
#> • Equally distributed equivalent income: 41783.21
#> • Mean income: 49190.12
#> • Observations: 1000
iq_atkinson(d$income, epsilon = 2)
#> 
#> ── Atkinson Index ──────────────────────────────────────────────────────────────
#> • Value: 0.4765
#> • Epsilon: 2
#> • Equally distributed equivalent income: 25750.78
#> • Mean income: 49190.12
#> • Observations: 1000

# With survey weights and a confidence interval
iq_atkinson(d$income, weights = d$weight, ci = TRUE)
#> 
#> ── Atkinson Index ──────────────────────────────────────────────────────────────
#> • Value: 0.1464
#> • Epsilon: 0.5
#> • Equally distributed equivalent income: 48852.42
#> • Mean income: 57233.43
#> • Observations: 1000
#> • 95% interval: [0.1298, 0.1713]
```
