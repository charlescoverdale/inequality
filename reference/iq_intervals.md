# Confidence intervals: method and tests

What `ci = TRUE` does, and how often the intervals held the true value
in simulations.

## Method

Most intervals are studentised bootstrap intervals, the method Davidson
(2009) recommends for the Gini. The function draws `R` new samples from
your data. In each it works out how many standard errors the measure is
away from the value in your data. The spread of those numbers replaces
the 1.96 of a textbook interval, so the interval can be longer on one
side, as it should be when a few incomes are very high.

The standard errors come from each person's influence on the measure.
For the Gini that is Davidson's equation 19, and the interval is built
around his corrected Gini. For the other measures it is the same step
with their own formulas. Davidson and Flachaire (2007) tested this
bootstrap for the Theil index and for poverty severity. For poverty it
worked well. For Theil it did better than the other standard methods,
but was still not accurate when the top incomes had a heavy tail, even
in very large samples. A bootstrap with a model of the top of the
distribution did better there. This package does not have that one.

There are two exceptions. Percentile ratios use the plain percentile
bootstrap. The poverty headcount uses Wilson's interval for a
proportion, and needs no bootstrap.

The bootstrap is random. Call
[`set.seed()`](https://rdrr.io/r/base/Random.html) first if you need the
same limits again.

## Weights

Weights are treated as survey weights: people are drawn with equal
chances and keep their weights. The intervals do not allow for clusters
or strata, so they are usually too narrow for surveys that have them.
The [convey](https://CRAN.R-project.org/package=convey) package does
that.

With weights, the correction to the Gini is 1 / (1 - S), where S is the
sum of the squared shares of the total weight. With equal weights that
is Davidson's n / (n - 1). The step to unequal weights is this package's
own. The second table below tests it.

## How often they were right

The tables show how often, in percent, a 95% interval held the true
value, by the number of people in the sample. Each figure comes from
1,000 samples, so it can be off by a point or two. The lognormal
population has a Gini of 0.43. The other is log-logistic with shape 2.5
and a Gini of 0.40, and very high incomes are more common in it. The
poverty line is the 20th percentile. A sample that gave no interval
counts as a miss.

|                   |           |     |     |      |            |     |     |      |
|-------------------|-----------|-----|-----|------|------------|-----|-----|------|
|                   | Lognormal |     |     |      | Heavy tail |     |     |      |
| People            | 30        | 50  | 200 | 1000 | 30         | 50  | 200 | 1000 |
| Gini              | 92        | 94  | 93  | 94   | 90         | 90  | 92  | 93   |
| Theil T           | 88        | 91  | 92  | 94   | 77         | 78  | 82  | 87   |
| Theil L           | 94        | 94  | 94  | 94   | 91         | 89  | 91  | 92   |
| Atkinson (0.5)    | 93        | 93  | 93  | 94   | 86         | 85  | 89  | 90   |
| Hoover            | 94        | 93  | 94  | 94   | 90         | 90  | 92  | 93   |
| Palma ratio       | 91        | 93  | 93  | 94   | 86         | 88  | 92  | 92   |
| Bottom 50% share  | 95        | 94  | 94  | 95   | 93         | 92  | 93  | 94   |
| P50-P90 share     | 85        | 89  | 91  | 94   | 79         | 83  | 89  | 91   |
| P90-P99 share     | 88        | 91  | 94  | 95   | 86         | 92  | 94  | 95   |
| Top 1% share      | 55        | 57  | 80  | 93   | 41         | 48  | 76  | 89   |
| P90/P10           | 96        | 97  | 97  | 96   | 97         | 96  | 97  | 96   |
| Poverty headcount | 97        | 96  | 98  | 95   | 96         | 95  | 96  | 94   |
| Poverty gap       | 94        | 97  | 96  | 96   | 93         | 98  | 96  | 95   |
| Poverty severity  | 94        | 96  | 96  | 96   | 91         | 96  | 96  | 95   |

With weights, in samples where the chance of answering rises with income
and varies from person to person, and the weight is one over that
chance:

|                   |           |     |     |      |            |     |     |      |
|-------------------|-----------|-----|-----|------|------------|-----|-----|------|
|                   | Lognormal |     |     |      | Heavy tail |     |     |      |
| People            | 30        | 50  | 200 | 1000 | 30         | 50  | 200 | 1000 |
| Gini              | 93        | 95  | 94  | 95   | 92         | 93  | 95  | 94   |
| Theil T           | 91        | 92  | 92  | 94   | 82         | 84  | 86  | 89   |
| Theil L           | 94        | 94  | 94  | 95   | 91         | 93  | 94  | 94   |
| Atkinson (0.5)    | 92        | 94  | 94  | 94   | 88         | 90  | 91  | 92   |
| Hoover            | 94        | 95  | 95  | 95   | 92         | 93  | 95  | 94   |
| Palma ratio       | 92        | 94  | 94  | 94   | 90         | 91  | 94  | 94   |
| Bottom 50% share  | 94        | 96  | 95  | 94   | 93         | 94  | 95  | 95   |
| P50-P90 share     | 88        | 90  | 91  | 93   | 81         | 85  | 91  | 93   |
| P90-P99 share     | 91        | 95  | 96  | 95   | 90         | 95  | 94  | 94   |
| Top 1% share      | 57        | 58  | 82  | 93   | 47         | 54  | 82  | 90   |
| P90/P10           | 95        | 97  | 96  | 95   | 95         | 97  | 97  | 97   |
| Poverty headcount | 94        | 96  | 94  | 96   | 93         | 95  | 96  | 95   |
| Poverty gap       | 82        | 96  | 95  | 95   | 81         | 97  | 96  | 96   |
| Poverty severity  | 81        | 95  | 96  | 96   | 81         | 95  | 96  | 96   |

The percentile bootstrap, which earlier versions used, held the true
Gini 79% of the time with 30 people and 91% with 200, in the lognormal
population.

## When to be careful

- **Theil T**, and any generalised entropy index with a higher alpha,
  when the top incomes have a heavy tail. With 1,000 people the interval
  was still right only 87% of the time.

- **The share of a small group at the top.** The top 1% of 200 people is
  2 people, and the interval was right 80% (lognormal) and 76% (heavy
  tail) of the time. With 1,000 people, and so 10 at the top, it was 93%
  and 89%, and with 5,000 it was 94% and 91%.
  [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  warns below about 10.

- **Poverty** when fewer than about 10 people in the sample are below
  the line.

The functions warn below 30 people for the Gini, Theil L, the Hoover
index, percentile ratios and poverty, and below 200 for everything else.
From there up, and apart from the cases above, every interval was right
at least 88% of the time. Uneven weights count as fewer people: the
number is the sum of the weights, squared, over the sum of the squared
weights.

## References

Davidson, R. (2009). "Reliable inference for the Gini index." *Journal
of Econometrics*, 150(1), 30-40.
[doi:10.1016/j.jeconom.2008.11.004](https://doi.org/10.1016/j.jeconom.2008.11.004)

Davidson, R. and Flachaire, E. (2007). "Asymptotic and bootstrap
inference for inequality and poverty measures." *Journal of
Econometrics*, 141(1), 141-166.
[doi:10.1016/j.jeconom.2007.01.009](https://doi.org/10.1016/j.jeconom.2007.01.009)
