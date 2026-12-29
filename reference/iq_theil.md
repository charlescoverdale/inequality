# Theil and other generalised entropy indices

Computes the Theil T index, the Theil L index (also called the mean log
deviation), or any other generalised entropy index GE(alpha). They are 0
when everyone has the same and have no fixed upper limit.

## Usage

``` r
iq_theil(
  x,
  weights = NULL,
  index = "T",
  na.rm = FALSE,
  ci = FALSE,
  R = 1000L,
  level = 0.95
)
```

## Arguments

- x:

  Numeric vector of incomes, one for each person or household. Zeros are
  allowed except for Theil L.

- weights:

  Optional numeric vector of survey weights: how many people each row
  stands for. Rows with a weight of zero are left out.

- index:

  `"T"` for Theil T (the default), `"L"` for Theil L, or a number of 0
  or more for GE(alpha).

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

An object of class `"iq_theil"`, a list with:

- value:

  The index.

- alpha:

  The alpha used.

- index_name:

  The name of the index.

- n:

  Number of rows used.

- se:

  Standard error.

- ci_lower, ci_upper, level:

  The interval and its confidence level.

`se`, `ci_lower`, `ci_upper` and `level` are `NULL` unless `ci = TRUE`.

## Details

These are the only inequality measures that ignore the units of income,
fall when a richer person gives to a poorer one, and split exactly into
inequality between and within groups (Shorrocks 1980).
[`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md)
does the split.

A higher alpha makes the index more sensitive to very high incomes;
close to 0 it is most sensitive to very low ones. Theil T is GE(1) and
Theil L is GE(0). GE(2) is half the squared coefficient of variation.

Theil L needs every income to be above zero, because it takes logs. The
others accept zeros. None accepts negative incomes.

The [ineq](https://CRAN.R-project.org/package=ineq) package numbers the
two Theil indices the other way round: `ineq::Theil(x, parameter = 0)`
is Theil T here, and `parameter = 1` is Theil L.

## References

Shorrocks, A. F. (1980). "The Class of Additively Decomposable
Inequality Measures." *Econometrica*, 48(3), 613-625.
[doi:10.2307/1913126](https://doi.org/10.2307/1913126)

## Examples

``` r
d <- iq_sample_data("income")

iq_theil(d$income)
#> 
#> ── Theil T (GE(1)) ─────────────────────────────────────────────────────────────
#> • Value: 0.3307
#> • Observations: 1000
iq_theil(d$income, index = "L")
#> 
#> ── Theil L (GE(0)) ─────────────────────────────────────────────────────────────
#> • Value: 0.3241
#> • Observations: 1000

# With survey weights and a confidence interval
iq_theil(d$income, weights = d$weight, ci = TRUE)
#> 
#> ── Theil T (GE(1)) ─────────────────────────────────────────────────────────────
#> • Value: 0.3175
#> • Observations: 1000
#> • 95% interval: [0.2758, 0.3937]
```
