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
For the Gini without weights that is Davidson's equation 19, and the
interval is built around the corrected Gini. For the other measures it
is the same step with their own formulas. Davidson and Flachaire (2007)
tested this bootstrap for the Theil index and for poverty severity. For
poverty it worked well. For Theil it did better than the other standard
methods, but was still not accurate when the top incomes had a heavy
tail, even in very large samples. A bootstrap with a model of the top of
the distribution did better there. This package does not have that one.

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

With weights, the correction to the Gini leaves out the pairs in which a
person is compared with themselves. It divides the Gini by 1 - S, where
S is the sum of p^2 x / m over all rows, p is a row's share of the total
weight, x its income and m the mean income. With equal weights that is
Davidson's n / (n - 1). The influence of a row is then how fast the
corrected Gini changes with its weight, the usual way to get the
variance of a weighted Gini (Langel and Tille, 2013). The correction for
unequal weights is this package's own, and so is the use of weights in
the bootstrap. The tables below test them.

In a small sample the standard error of the Gini is therefore a little
larger with weights that are almost equal than with none: by 8 to 10 per
cent on average with 30 people, 2 with 200 and less than 1 with 1,000.
With ten people and one very high income it can be several times larger,
or far smaller.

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
| Atkinson (2)      | 94        | 94  | 94  | 94   | 92         | 91  | 94  | 94   |
| Atkinson (3)      | 92        | 92  | 93  | 94   | 80         | 79  | 77  | 72   |
| Hoover            | 94        | 93  | 94  | 94   | 90         | 90  | 92  | 93   |
| Palma ratio       | 91        | 93  | 93  | 94   | 86         | 88  | 92  | 92   |
| Bottom 50% share  | 95        | 94  | 94  | 95   | 93         | 92  | 93  | 94   |
| P50-P90 share     | 85        | 89  | 91  | 94   | 79         | 83  | 89  | 91   |
| P90-P99 share     | 88        | 91  | 94  | 95   | 86         | 92  | 94  | 95   |
| Top 1% share      | 55        | 57  | 80  | 93   | 41         | 48  | 76  | 89   |
| P90/P10           | 96        | 97  | 97  | 96   | 97         | 96  | 97  | 96   |
| P99/P50           | 58        | 66  | 89  | 95   | 40         | 57  | 88  | 94   |
| Poverty headcount | 97        | 96  | 98  | 95   | 96         | 95  | 96  | 94   |
| Poverty gap       | 94        | 97  | 96  | 96   | 93         | 98  | 96  | 95   |
| Poverty severity  | 94        | 96  | 96  | 96   | 91         | 96  | 96  | 95   |

With weights it matters who answers the survey. This table is for 200
people. The weight is one over the chance of answering, and there are
four kinds of survey:

- **rises**: the chance rises with income, from between 0.2 and 0.6 for
  the poorest to between 0.6 and 1 for the richest

- **falls**: the same, but it falls with income

- **steep**: it falls fast, from 1 in 2 at the median to 1 in 5 at four
  times the median

- **few**: it has nothing to do with income, but a third of people are
  ten times harder to reach, so about 1 row in 20 stands for a third of
  the population

|                   |           |       |       |     |            |       |       |     |
|-------------------|-----------|-------|-------|-----|------------|-------|-------|-----|
|                   | Lognormal |       |       |     | Heavy tail |       |       |     |
| Weights           | rises     | falls | steep | few | rises      | falls | steep | few |
| Gini              | 94        | 95    | 89    | 92  | 94         | 91    | 83    | 90  |
| Theil T           | 92        | 90    | 82    | 90  | 86         | 81    | 69    | 82  |
| Theil L           | 94        | 94    | 87    | 92  | 94         | 89    | 80    | 88  |
| Atkinson (0.5)    | 94        | 93    | 85    | 92  | 91         | 85    | 75    | 86  |
| Atkinson (2)      | 94        | 95    | 92    | 93  | 94         | 93    | 87    | 88  |
| Atkinson (3)      | 90        | 94    | 93    | 90  | 73         | 79    | 77    | 74  |
| Hoover            | 95        | 95    | 89    | 92  | 95         | 91    | 85    | 90  |
| Palma ratio       | 94        | 94    | 87    | 91  | 94         | 89    | 82    | 88  |
| Bottom 50% share  | 95        | 94    | 90    | 93  | 95         | 94    | 87    | 90  |
| P50-P90 share     | 91        | 90    | 84    | 91  | 91         | 84    | 72    | 88  |
| P90-P99 share     | 96        | 93    | 90    | 88  | 94         | 94    | 92    | 87  |
| Top 1% share      | 82        | 70    | 52    | 79  | 82         | 66    | 46    | 72  |
| P90/P10           | 96        | 97    | 95    | 92  | 97         | 97    | 96    | 91  |
| P99/P50           | 94        | 84    | 52    | 91  | 93         | 79    | 44    | 90  |
| Poverty headcount | 94        | 96    | 95    | 88  | 96         | 94    | 95    | 90  |
| Poverty gap       | 95        | 96    | 95    | 89  | 96         | 95    | 96    | 90  |
| Poverty severity  | 96        | 97    | 96    | 90  | 96         | 95    | 96    | 92  |

The Gini in the same surveys by sample size. The rows in brackets show
in what percentage of samples
[`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md)
gave a warning:

|                 |           |     |     |      |            |     |     |      |
|-----------------|-----------|-----|-----|------|------------|-----|-----|------|
|                 | Lognormal |     |     |      | Heavy tail |     |     |      |
| People          | 30        | 50  | 200 | 1000 | 30         | 50  | 200 | 1000 |
| rises           | 92        | 95  | 94  | 95   | 92         | 93  | 94  | 94   |
| (warned, rises) | 100       | 0   | 0   | 0    | 100        | 0   | 0   | 0    |
| falls           | 88        | 90  | 95  | 93   | 87         | 88  | 91  | 92   |
| (warned, falls) | 100       | 79  | 16  | 0    | 100        | 77  | 16  | 0    |
| steep           | 79        | 82  | 89  | 92   | 75         | 76  | 83  | 85   |
| (warned, steep) | 100       | 100 | 100 | 4    | 100        | 100 | 100 | 7    |
| few             | 85        | 86  | 92  | 94   | 84         | 86  | 90  | 90   |
| (warned, few)   | 78        | 92  | 28  | 0    | 78         | 90  | 29  | 0    |

The percentile bootstrap, which earlier versions used, held the true
Gini 79% of the time with 30 people and 91% with 200, in the lognormal
population without weights.

## When to be careful

- **Surveys that rich people are less likely to answer.** A few rows
  with large weights then stand for the top, and most intervals are too
  narrow. With 200 people and a chance that falls fast ("steep"), the
  interval for the Gini was right 89% (lognormal) and 83% (heavy tail)
  of the time, and with 1,000 people 92% and 85%. The functions warn
  when the highest incomes have large weights and the sample is small
  for that. Here they always did with 200 people, and seldom with 1,000,
  although the heavy tail still needed it. The rule was found by trial.

- **Theil T**, and any generalised entropy index with a higher alpha,
  when the top incomes have a heavy tail. With 1,000 people and no
  weights the interval was still right only 87% of the time. There is no
  warning for this in samples of 200 or more.

- **The share of a small group at the top or bottom.** The top 1% of 200
  people is 2 people, and the interval was right 80% (lognormal) and 76%
  (heavy tail) of the time. With 1,000 people, and so 10 at the top, it
  was 93% and 89%, and with 5,000 it was 94% and 91%.
  [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  warns when a part has fewer than about 10.

- **Percentile ratios far from the middle.** With 50 people there is
  hardly anyone above P99, and the interval for P99/P50 was right 66%
  and 57% of the time.
  [`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md)
  warns when fewer than 3 people are beyond a percentile, or more for a
  level above 95%.

- **The Gini when very high incomes are more common than in these
  tables.** In a log-logistic population with shape 1.5 the interval was
  right 80% of the time with 200 people, 85% with 1,000 and 84% with
  5,000. There is no warning for this.

- **The Atkinson index with a high `epsilon`.** It rests on the very
  lowest incomes. For Atkinson (3) and the heavy tail the interval was
  right 72% of the time with 1,000 people, no better than with 30. Where
  very low incomes are more common, 2 is too high as well. In two Dagum
  populations, where 1.4% and 3.3% of people have less than a tenth of
  the median income, the interval for Atkinson (2) was right 86% and 68%
  of the time with 1,000 people, and 88% and 68% with 5,000. In the
  tables above 0.2% and 0.3% have so little. Atkinson (1.5) did well in
  all four.
  [`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md)
  always warns above 2, and from 1 to 2 when too many of the lowest
  tenth of incomes in your sample are close to zero for the `epsilon`
  you chose. For Atkinson (2) it did so in at least 80% of samples from
  the first Dagum population and 98% from the second.

- **Poverty** when fewer than about 10 people in the sample are below
  the line.

The functions also warn below 30 people for the Gini, Theil L, the
Hoover index, percentile ratios and poverty, and below 200 for
everything else. Uneven weights count as fewer people: the number is the
sum of the weights, squared, over the sum of the squared weights.

Leave out Theil T, P99/P50, the top 1% and Atkinson (3). Then, wherever
fewer than half of the samples gave a warning, the intervals were right
at least 88% of the time without weights and 87% with them, except in
the "steep" survey with the heavy tail, where it was 80%. No warning is
not a promise: nothing in a sample shows that it holds no rich people.

## References

Davidson, R. (2009). "Reliable inference for the Gini index." *Journal
of Econometrics*, 150(1), 30-40.
[doi:10.1016/j.jeconom.2008.11.004](https://doi.org/10.1016/j.jeconom.2008.11.004)

Davidson, R. and Flachaire, E. (2007). "Asymptotic and bootstrap
inference for inequality and poverty measures." *Journal of
Econometrics*, 141(1), 141-166.
[doi:10.1016/j.jeconom.2007.01.009](https://doi.org/10.1016/j.jeconom.2007.01.009)

Langel, M. and Tille, Y. (2013). "Variance estimation of the Gini index:
revisiting a result several times published." *Journal of the Royal
Statistical Society: Series A*, 176(2), 521-540.
[doi:10.1111/j.1467-985X.2012.01048.x](https://doi.org/10.1111/j.1467-985X.2012.01048.x)
