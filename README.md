
<!-- README.md is made from README.Rmd by data-raw/readme.R. Edit README.Rmd. -->

# inequality

<!-- badges: start -->

[![CRAN
status](https://www.r-pkg.org/badges/version/inequality)](https://CRAN.R-project.org/package=inequality)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/inequality)](https://CRAN.R-project.org/package=inequality)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/inequality)](https://CRAN.R-project.org/package=inequality)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![License:
MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT)
<!-- badges: end -->

**This package is experimental.** The measures are standard, but some of
the confidence intervals are the package’s own extensions of published
methods.

Measure how unequal incomes are in R, with survey weights and confidence
intervals.

## What the package does

`inequality` calculates the usual measures of inequality and poverty
from data on people or households: the Gini index, the Theil, Atkinson
and generalised entropy indices, the Palma ratio, percentile ratios and
income shares. It can also split inequality into the part between groups
and the part within them.

Three things to know when you measure inequality:

- The measures give different weight to the top, middle and bottom of
  the distribution, so they can disagree about which of two places is
  more unequal
- Surveys come with weights, because some people are more likely to
  answer than others. Every function takes them
- Confidence intervals are often too narrow in small samples, because a
  few very high incomes have a large effect. The intervals here were
  tested on simulated samples, and [the
  results](https://charlescoverdale.github.io/inequality/reference/iq_intervals.html)
  show where they fall short

A [working
paper](https://charlescoverdale.github.io/files/coverdale_inequality_2026.pdf)
describes the methods.

## How is this different from what already exists?

R has several good packages for this, and the right one depends on your
data:

- [ineq](https://CRAN.R-project.org/package=ineq) has the classic
  indices, Lorenz curves and poverty measures. It takes no survey
  weights for its indices and gives no intervals
- [wINEQ](https://CRAN.R-project.org/package=wINEQ) takes weights, has a
  bootstrap, and covers many more indices than this package, including
  ones for ordered categories such as health ratings
- [convey](https://CRAN.R-project.org/package=convey) works with the
  `survey` package. Use it if your sample is clustered or stratified and
  you know the design

We built `inequality` for the most common case, a column of incomes and
a column of weights. It puts income shares, poverty and the split
between and within groups beside the usual indices, and its intervals
follow the method that Davidson (2009) recommends for the Gini.

## Installation

``` r
install.packages("inequality")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/inequality")
```

This page describes the development version, which has fewer functions
than the one on CRAN and better intervals. The [change
log](https://charlescoverdale.github.io/inequality/news/) says what to
use in place of the functions that have gone.

## Examples

The examples use made-up data that come with the package: 1,000 people
in three groups, with weights that say how many people each one stands
for.

### 1. How unequal are these incomes?

``` r
library(inequality)
d <- iq_sample_data("grouped")

set.seed(1)
iq_gini(d$income, weights = d$weight, ci = TRUE)
#> 
#> -- Gini Coefficient ------------------------------------------------------------
#> * Gini: 0.477
#> * Corrected for sample size: 0.4776
#> * Observations: 1000
#> * 95% interval: [0.4396, 0.5513]
```

The Gini runs from 0, where everyone has the same, towards 1, where one
person has everything. The interval reaches further up than down,
because a sample is more likely to miss a very high income than to have
one too many.

### 2. Who gets what?

``` r
iq_shares(d$income, weights = d$weight)
#> 
#> -- Income Shares ---------------------------------------------------------------
#> * Bottom 50%: 19.3% of income (50% of population)
#> * P50-P90: 43% of income (40% of population)
#> * P90-P99: 26.5% of income (9% of population)
#> * Top 1%: 11.2% of income (1% of population)
#> * Observations: 1000
```

``` r
curve <- iq_lorenz(d$income, weights = d$weight)

# plot(curve) draws a quick version of this chart
```

<img src="man/figures/README-lorenz-1.png" alt="Lorenz curve of the sample data, below a dashed line for equal incomes. The poorest half of people have about a fifth of the income."  />

<sub>The code for the charts on this page is in
[README.Rmd](https://github.com/charlescoverdale/inequality/blob/main/README.Rmd).</sub>

The chart lines people up from poorest to richest and adds up their
income. The poorest half receive 19% of it. The richest tenth, the last
two rows of the table added together, receive 38%.

### 3. Do other measures tell the same story?

``` r
in_a <- d[d$group == "A", ]
in_c <- d[d$group == "C", ]

group_a <- iq_compare(in_a$income, weights = in_a$weight)$table
group_c <- iq_compare(in_c$income, weights = in_c$weight)$table
data.frame(measure = group_a$measure,
           group_a = round(group_a$value, 2), group_c = round(group_c$value, 2))
#>            measure group_a group_c
#> 1             Gini    0.32    0.49
#> 2    Theil T (GE1)    0.17    0.46
#> 3    Theil L (GE0)    0.17    0.44
#> 4 Atkinson (e=0.5)    0.08    0.20
#> 5 Atkinson (e=1.0)    0.16    0.35
#> 6      Palma ratio    1.17    3.01
#> 7           Hoover    0.23    0.35
#> 8          P90/P10    4.48    9.64
#> 9          P80/P20    2.81    4.52
```

Group C is more unequal than group A on all nine. By how much depends on
the question: its Gini is 1.5 times as high, and its Palma ratio, which
sets the richest tenth against the poorest four tenths, 2.6 times.

### 4. Is the gap between groups or inside them?

``` r
iq_decompose(d$income, d$group, weights = d$weight)
#> 
#> -- Between and Within Groups (Theil T (GE(1))) ---------------------------------
#> * Total: 0.4649
#> * Between: 0.1254 (27%)
#> * Within: 0.3395 (73%)
#> 
#> -- Groups --
#> 
#> * A: n=400, mean=34772, pop=36.7%, income=20.6%
#> * B: n=350, mean=49662, pop=34.8%, income=27.8%
#> * C: n=250, mean=112553, pop=28.5%, income=51.6%
```

Average incomes differ a lot between the three groups. Even so, 73% of
the inequality is among people in the same group. That is not quite what
would be left without the gaps between groups. If each group were scaled
to the same average income, 59% of today’s figure would remain.

### 5. How many people are poor?

``` r
set.seed(1)
iq_poverty(d$income, line = 20000, weights = d$weight, ci = TRUE)
#> 
#> -- Poverty Measures (line = 20000) ---------------------------------------------
#> * Headcount: 16.5%, [14.5, 18.7]
#> * Gap: 0.0501, [0.0427, 0.0584]
#> * Severity: 0.0212, [0.0174, 0.0259]
#> * Below the line: 216 of 1000 observations
#> i 95% intervals in brackets.
```

About 16.5% of people are below a line of 20,000. Without the weights it
would look like 21.6%, because poorer people were more likely to answer
this survey. The gap says how far below they are: their average
shortfall, as a share of the line and counting everyone else as zero, is
5.0%.

## Functions

### Indices

| Function        | What it gives you                                      |
|-----------------|--------------------------------------------------------|
| `iq_gini()`     | Gini coefficient                                       |
| `iq_theil()`    | Theil T, Theil L and other generalised entropy indices |
| `iq_atkinson()` | Atkinson index, for a chosen aversion to inequality    |
| `iq_compare()`  | Nine measures in one table                             |

### Shares and ratios

| Function | What it gives you |
|----|----|
| `iq_shares()` | Share of income going to each part of the population |
| `iq_lorenz()` | Lorenz curve, with a plot |
| `iq_palma()` | Palma ratio: the richest 10% over the poorest 40% |
| `iq_percentile_ratio()` | P90/P10, P80/P20 or any other pair |

### Groups and poverty

| Function         | What it gives you                    |
|------------------|--------------------------------------|
| `iq_decompose()` | Inequality between and within groups |
| `iq_poverty()`   | Poverty headcount, gap and severity  |

### Sample data

| Function           | What it gives you                            |
|--------------------|----------------------------------------------|
| `iq_sample_data()` | Made-up incomes and weights to try things on |

### Good to know

- **Getting at the numbers.** Each function returns a list.
  `iq_gini(x)$gini` is the number itself, and `iq_compare(x)$table` a
  data frame
- **Intervals.** Add `ci = TRUE`. The Lorenz curve and the group split
  have none. The bootstrap is random, so call `set.seed()` first if you
  need the same limits again
- **How far to trust them.** In samples of 200 lognormal incomes, 95%
  intervals held the true Gini 93% of the time and the true top 1% share
  80%. When rich people are less likely to answer, a few rows stand for
  the top and intervals are too narrow. The package warns when it can
  see a problem like that, but it cannot see that a sample holds no rich
  people. With a top as heavy as that of US incomes or of wealth, the
  interval for the Gini was right 80 to 85% of the time, and there is no
  warning. `?iq_intervals` has the full tables
- **Zeros** are accepted wherever the measure is defined. Theil L and
  the Atkinson index at 1 or more need every income to be above zero
- **Negative values,** such as net debts, stop with an error unless you
  set `negatives = "keep"`
- **Missing values** stop with an error unless you set `na.rm = TRUE`

## Academic references

- Bourguignon, F. (1979). Decomposable Income Inequality Measures.
  *Econometrica*, 47(4), 901-920.
  [doi:10.2307/1914138](https://doi.org/10.2307/1914138). How inequality
  splits between and within groups, and why Theil T and Theil L do it
  most neatly
- Davidson, R. (2009). Reliable inference for the Gini index. *Journal
  of Econometrics*, 150(1), 30-40.
  [doi:10.1016/j.jeconom.2008.11.004](https://doi.org/10.1016/j.jeconom.2008.11.004).
  The correction for small samples, the standard error and the bootstrap
  used here for the Gini
- Davidson, R. and Flachaire, E. (2007). Asymptotic and bootstrap
  inference for inequality and poverty measures. *Journal of
  Econometrics*, 141(1), 141-166.
  [doi:10.1016/j.jeconom.2007.01.009](https://doi.org/10.1016/j.jeconom.2007.01.009).
  Tests the bootstrap on the Theil index, where very high incomes make
  it unreliable, and on poverty, where it works well
- Foster, J., Greer, J. and Thorbecke, E. (1984). A Class of
  Decomposable Poverty Measures. *Econometrica*, 52(3), 761-766.
  [doi:10.2307/1913475](https://doi.org/10.2307/1913475). The family of
  poverty measures that the headcount, gap and severity belong to

## Related packages

| Package | What it adds |
|----|----|
| [hmrc](https://github.com/charlescoverdale/hmrc) | UK taxpayers and tax by band of income |
| [ato](https://github.com/charlescoverdale/ato) | Australian incomes and tax by postcode and occupation |
| [inflateR](https://github.com/charlescoverdale/inflateR) | Puts incomes from different years into the prices of one year |

## Licence

MIT. Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/inequality/issues).

## Keywords

inequality, Gini, Theil, Atkinson, Lorenz curve, Palma ratio, income
shares, poverty, headcount, decomposition, income distribution, wealth,
survey weights, confidence intervals, bootstrap
