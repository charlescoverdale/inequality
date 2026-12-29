# Several inequality measures side by side

Computes nine measures for the same data and returns them in one table:
the Gini, Theil T and L, the Atkinson index at two levels of aversion,
the Palma ratio, the Hoover index, P90/P10 and P80/P20. Different
measures look at different parts of the distribution, so it is worth
seeing whether they agree.

## Usage

``` r
iq_compare(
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

An object of class `"iq_comparison"`, a list with:

- table:

  A data frame with columns `measure` and `value`, and `ci_lower` and
  `ci_upper` if `ci = TRUE`.

- n:

  Number of rows used.

- level:

  The confidence level, or `NULL`.

- gini_corrected:

  The Gini corrected for the size of the sample, as in
  [`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md),
  if `ci = TRUE`. Its interval is built around this value, which is a
  little above the one in the table, so in a very small sample the value
  in the table can lie below the interval.

## Details

The Hoover index is the share of all income that would have to change
hands to give everyone the same. The others have their own functions and
help pages, and the table gives the same answers.

A measure that is undefined for your data is `NA`, with a warning that
names it. Theil L and the Atkinson index at 1 need every income to be
above zero. With `negatives = "keep"`, negative values rule out all
Theil and Atkinson rows as well, and rows that divide by something that
is zero or below are `NA`.

With `ci = TRUE`, all intervals come from the same bootstrap samples,
which is quicker than calling each function.

## Examples

``` r
d <- iq_sample_data("income")
iq_compare(d$income, weights = d$weight)
#> 
#> ── Inequality Comparison (n = 1000) ────────────────────────────────────────────
#> • Gini 0.4237
#> • Theil T (GE1) 0.3175
#> • Theil L (GE0) 0.3180
#> • Atkinson (e=0.5) 0.1464
#> • Atkinson (e=1.0) 0.2724
#> • Palma ratio 2.0767
#> • Hoover 0.3069
#> • P90/P10 7.5608
#> • P80/P20 3.8166

# An interval for every row
iq_compare(d$income, weights = d$weight, ci = TRUE)
#> 
#> ── Inequality Comparison (n = 1000) ────────────────────────────────────────────
#> • Gini 0.4237, [0.4019, 0.4574]
#> • Theil T (GE1) 0.3175, [0.2757, 0.3981]
#> • Theil L (GE0) 0.3180, [0.2858, 0.3682]
#> • Atkinson (e=0.5) 0.1464, [0.1313, 0.173]
#> • Atkinson (e=1.0) 0.2724, [0.2486, 0.3082]
#> • Palma ratio 2.0767, [1.8284, 2.5139]
#> • Hoover 0.3069, [0.2913, 0.3289]
#> • P90/P10 7.5608, [7.0588, 8.3457]
#> • P80/P20 3.8166, [3.5084, 4.201]
#> ℹ 95% intervals in brackets.
#> ℹ The interval for the Gini is built around the Gini corrected for sample size,
#>   0.4242.
```
