# Inequality between and within groups

Splits a generalised entropy index in two: the inequality that comes
from groups having different average incomes, and the inequality inside
each group. The two parts add up exactly to the total.

## Usage

``` r
iq_decompose(x, group, weights = NULL, index = "T", na.rm = FALSE)
```

## Arguments

- x:

  Numeric vector of incomes, one for each person or household. Zeros are
  allowed except for Theil L.

- group:

  The group of each person: text, a factor or numbers, as long as `x`.
  Rows with a missing group are removed if `na.rm = TRUE`.

- weights:

  Optional numeric vector of survey weights: how many people each row
  stands for. Rows with a weight of zero are left out.

- index:

  `"T"` for Theil T (the default), `"L"` for Theil L, or a number of 0
  or more for GE(alpha).

- na.rm:

  Remove rows with missing values? Default `FALSE`, which stops if there
  are any.

## Value

An object of class `"iq_decomposition"`, a list with:

- total:

  The index for everyone.

- between, within:

  The two parts.

- groups:

  A data frame with one row for each group and columns `group`, `n`
  (rows), `mean_income`, `pop_share`, `income_share` and `within_ge`
  (the index inside that group).

- index_name:

  The name of the index.

## Details

`between` is the index that would remain if everyone had the average
income of their group. `within` adds up the groups' own indices, each
times a weight. The weights are income shares for Theil T and population
shares for Theil L (Bourguignon 1979), so for those two it is an average
of the groups. For any other index the weights are the population share
times the group's relative mean to the power alpha, which need not add
up to 1. The Gini does not split this way.

`within` is not what would be left if every group had the same mean,
except for Theil L. For the others, equal means would also change the
weights.

There is no confidence interval.

## References

Bourguignon, F. (1979). "Decomposable Income Inequality Measures."
*Econometrica*, 47(4), 901-920.
[doi:10.2307/1914138](https://doi.org/10.2307/1914138)

## Examples

``` r
d <- iq_sample_data("grouped")
iq_decompose(d$income, d$group, weights = d$weight)
#> 
#> ── Between and Within Groups (Theil T (GE(1))) ─────────────────────────────────
#> • Total: 0.4649
#> • Between: 0.1254 (27%)
#> • Within: 0.3395 (73%)
#> 
#> ── Groups ──
#> 
#> • A: n=400, mean=34772, pop=36.7%, income=20.6%
#> • B: n=350, mean=49662, pop=34.8%, income=27.8%
#> • C: n=250, mean=112553, pop=28.5%, income=51.6%

# The same split for Theil L
iq_decompose(d$income, d$group, weights = d$weight, index = "L")
#> 
#> ── Between and Within Groups (Theil L (GE(0))) ─────────────────────────────────
#> • Total: 0.3906
#> • Between: 0.1215 (31.1%)
#> • Within: 0.2691 (68.9%)
#> 
#> ── Groups ──
#> 
#> • A: n=400, mean=34772, pop=36.7%, income=20.6%
#> • B: n=350, mean=49662, pop=34.8%, income=27.8%
#> • C: n=250, mean=112553, pop=28.5%, income=51.6%
```
