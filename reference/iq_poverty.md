# Poverty measures

Computes three measures of poverty for a poverty line that you choose.
They are the Foster, Greer and Thorbecke (1984) family, each answering
one more question than the last:

## Usage

``` r
iq_poverty(
  x,
  line,
  weights = NULL,
  na.rm = FALSE,
  ci = FALSE,
  R = 1000L,
  level = 0.95
)
```

## Arguments

- x:

  Numeric vector of incomes, one for each person or household.

- line:

  The poverty line: one number above zero, in the units of `x`.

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

## Value

An object of class `"iq_poverty"`, a list with:

- headcount, gap, severity:

  The three measures, from 0 to 1.

- line:

  The poverty line.

- n:

  Number of rows used.

- n_poor:

  Number of rows below the line.

- ci:

  If `ci = TRUE`, a list with `headcount`, `gap` and `severity`, each
  with `lower` and `upper`. Otherwise `NULL`.

- level:

  The confidence level, or `NULL`.

## Details

- **Headcount**: what share of people are below the line?

- **Gap**: how far below? The average shortfall as a share of the line,
  with a shortfall of zero for people above it.

- **Severity**: the average of the squared shortfalls, which counts
  people far below the line for more.

Someone exactly on the line does not count as poor. Foster, Greer and
Thorbecke (1984) did count them; their review of 2010 does as this
function does. Only the headcount depends on it.

Intervals take the line as known. If you set it from the same data, for
example at 60% of the median, they leave out that extra uncertainty.

The interval for the headcount is Wilson's, which also works when nobody
in the sample is poor. The other two use the bootstrap; see
[iq_intervals](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md).
They need about 10 people below the line to be reliable (Davidson and
Flachaire 2007), and the function warns when there are fewer.

## References

Davidson, R. and Flachaire, E. (2007). "Asymptotic and bootstrap
inference for inequality and poverty measures." *Journal of
Econometrics*, 141(1), 141-166.
[doi:10.1016/j.jeconom.2007.01.009](https://doi.org/10.1016/j.jeconom.2007.01.009)

Foster, J., Greer, J. and Thorbecke, E. (1984). "A Class of Decomposable
Poverty Measures." *Econometrica*, 52(3), 761-766.
[doi:10.2307/1913475](https://doi.org/10.2307/1913475)

Foster, J., Greer, J. and Thorbecke, E. (2010). "The
Foster-Greer-Thorbecke (FGT) poverty measures: 25 years later." *The
Journal of Economic Inequality*, 8(4), 491-524.
[doi:10.1007/s10888-010-9136-1](https://doi.org/10.1007/s10888-010-9136-1)

Wilson, E. B. (1927). "Probable Inference, the Law of Succession, and
Statistical Inference." *Journal of the American Statistical
Association*, 22(158), 209-212.
[doi:10.1080/01621459.1927.10502953](https://doi.org/10.1080/01621459.1927.10502953)

## Examples

``` r
d <- iq_sample_data("income")
iq_poverty(d$income, line = 20000)
#> 
#> ── Poverty Measures (line = 20000) ─────────────────────────────────────────────
#> • Headcount: 23.5%
#> • Gap: 0.0795
#> • Severity: 0.0372
#> • Below the line: 235 of 1000 observations

# With survey weights and confidence intervals
iq_poverty(d$income, line = 20000, weights = d$weight, ci = TRUE)
#> 
#> ── Poverty Measures (line = 20000) ─────────────────────────────────────────────
#> • Headcount: 18.1%, [16, 20.4]
#> • Gap: 0.0597, [0.0519, 0.0688]
#> • Severity: 0.0274, [0.023, 0.0329]
#> • Below the line: 235 of 1000 observations
#> ℹ 95% intervals in brackets.
```
