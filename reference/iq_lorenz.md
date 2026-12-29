# Lorenz curve

Computes the Lorenz curve: line people up from poorest to richest, and
it gives the share of all income held by the poorest 10%, 20% and so on.
If everyone had the same it would be a straight diagonal line. Twice the
area between the curve and that line is the Gini coefficient. Use
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) to draw it.

## Usage

``` r
iq_lorenz(x, weights = NULL, na.rm = FALSE)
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

## Value

An object of class `"iq_lorenz"`, a list with:

- curve:

  A data frame with columns `cum_pop` and `cum_income`, the shares of
  people and of income counted so far. It starts at 0, 0 and ends at 1,
  1.

- gini:

  The Gini coefficient.

- n:

  Number of rows used.

## Details

Zeros are allowed and negative incomes are not. If every income is zero
there is no curve, and the function stops.

## References

Lorenz, M. O. (1905). "Methods of Measuring the Concentration of
Wealth." *Publications of the American Statistical Association*, 9(70),
209-219. [doi:10.2307/2276207](https://doi.org/10.2307/2276207)

## Examples

``` r
d <- iq_sample_data("income")
lorenz <- iq_lorenz(d$income, weights = d$weight)
lorenz
#> 
#> ── Lorenz Curve ────────────────────────────────────────────────────────────────
#> • Gini: 0.4237
#> • Income share of the poorest half: 21.4%
#> • Observations: 1000
#> ℹ Draw it with `plot()`.
plot(lorenz)
```
