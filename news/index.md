# Changelog

## inequality (development version)

### Cut to eleven functions

The package had 18 functions. It now does one thing: say how unequal a
set of incomes is, with weights and an interval that has been tested.
The seven that have gone measured something else, or are covered better
by another package.

| Removed | Use instead |
|----|----|
| `iq_hoover()` | The Hoover row of [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md) |
| `iq_sgini()` | [`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md), which is the case `delta = 2` |
| `iq_kolm()` | `wINEQ::Kolm()`, with a `parameter` that suits your units |
| `iq_polarisation()` | `wINEQ::Wolfson()`, which gives twice the value |
| `iq_concentration()` | `rineq::ci()` |
| `iq_kakwani()` | `wINEQ::Kakwani(income, rate = FALSE, Tax = tax)`; for a benefit, `agriEquity::progressivity_index()` |
| `iq_growth_incidence()` | `quantile(later, p) / quantile(earlier, p) - 1` |
| Sen and Watts in [`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md) | [`ineq::Sen()`](https://rdrr.io/pkg/ineq/man/pov.html) and [`ineq::Watts()`](https://rdrr.io/pkg/ineq/man/pov.html) |
| `iq_gini(normalised = TRUE)` | `GiniWegNeg::Gini_RSV()` |
| `iq_gini(method = )` | One method now, described in [`?iq_intervals`](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md) |
| `iq_sample_data("panel")` | It was only used by `iq_growth_incidence()` |

[`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
has nine rows, without the S-Gini, Kolm and Wolfson ones.

### If you used a removed function

These faults are in version 0.2.2:

- `iq_growth_incidence()` took growth at the top of each bin and
  labelled it with the middle, so its last point was the growth of the
  single highest income. On the sample panel, growth at percentile 97.5
  was 5.8% and should be 7.9%. With `na.rm = TRUE` it dropped missing
  incomes from each period separately, which in a panel compares two
  different sets of people.
- `iq_kakwani()` called benefits for the poor regressive and benefits
  for the rich progressive.
- `iq_concentration()` and `iq_kakwani()` gave results that depended on
  the order of the rows when people had the same rank. The Wagstaff
  correction was wrong when the lower bound was not zero. The sign was
  reversed when the outcome had a negative mean.
- `iq_kolm()` at its default says little about inequality. With incomes
  in the tens of thousands, it is almost exactly the mean less the
  lowest income.
- `iq_sgini()` was slightly off in small samples unless `delta` was 2.
- `iq_hoover()` returned 0 when the mean was zero, and a number when it
  was negative. The index has no meaning in either case.
- Their intervals were too narrow, for the reasons below.

### Better intervals: results change

- **Almost every interval has a new method, and most are wider.** The
  old one, a percentile bootstrap, held the true value too rarely: 79%
  of the time for the Gini of 30 lognormal incomes and 91% for 200,
  where it should be 95%. The new one manages 92% and 93%. The Gini now
  follows Davidson (2009): a correction for small samples, a standard
  error to match, and a studentised bootstrap. The other measures use
  the last two steps with their own formulas. The poverty headcount uses
  Wilson’s interval. Only percentile ratios keep the percentile
  bootstrap, which works for them as long as a few people lie beyond
  each percentile.
  [`?iq_intervals`](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md)
  explains the method and shows how often each interval was right.

- **The standard error of a weighted Gini was too small when rich people
  had large weights.** It used Davidson’s term for equal weights. It now
  follows the change in the Gini with each weight, as in Langel and
  Tille (2013). In samples of 50 where few rich people answer, a 95%
  interval held the true value 69 to 74% of the time and now does so 76
  to 82%. Where the weights have nothing to do with income it does
  slightly worse in small samples: 84 to 85% with 30 people, against 88
  to 89, and 86% with 50, against 87 to 88. Without weights nothing
  changes. The tables in
  [`?iq_intervals`](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md)
  and the paper are new.

- [`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md)
  also returns `gini_corrected`, the Gini corrected for the size of the
  sample. `gini` has not changed. With weights the correction leaves out
  each person’s pair with themselves, so for incomes of zero or more it
  cannot pass 1.
  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
  prints the corrected Gini too when `ci = TRUE`, because the interval
  is built around it.

- With `weights`, people are drawn with equal probability and keep their
  weights. They were drawn in proportion to their weight, which left out
  the variation that weights add and made intervals too narrow.

- A warning says when an interval is likely to be too narrow:

  - the sample is worth fewer than 30 people for the Gini, Theil L, the
    Hoover index, percentile ratios and poverty, or fewer than 200 for
    the others
  - the highest incomes have large weights, as when rich people are less
    likely to answer, so that few rows stand for the top
  - fewer than 3 people lie beyond a percentile in
    [`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md).
    The 95% interval for P99/P50 with 50 people was right about 60% of
    the time
  - `epsilon` is above 2 in
    [`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md),
    or above 1 when very low incomes are common in your data. For
    Atkinson (3) and incomes with a heavy tail the interval was right
    72% of the time, even with 1,000 people. For Atkinson (2) it was
    right 68% where 3% of people had less than a tenth of the median
    income
  - fewer than about 10 people are in a part of
    [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md),
    at either end, or below the poverty line. Uneven weights count as
    fewer people

  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
  warns about its percentile ratios as well. Not every bad interval gets
  a warning.
  [`?iq_intervals`](https://charlescoverdale.github.io/inequality/reference/iq_intervals.md)
  says which do not.

- A measure that is `NA` has no interval.
  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
  used to print one beside it.

### Other results that change

- [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  takes shares from the interpolated Lorenz curve. Rounding error left
  out the richest person for about half of all sample sizes, so shares
  did not add to 1. On the sample data the top 1% share was 6.6% and is
  now 7.3%. Tied incomes in a different order no longer change the
  answer.

- [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md)
  with `na.rm = TRUE` removes the same rows from `group` as from `x`.
  Group labels moved by a row for each missing income, so group means
  were wrong. A missing group now stops, or is removed with
  `na.rm = TRUE`.

- [`iq_theil()`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md),
  [`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md),
  [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md)
  and
  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
  accept zeros wherever the index is defined: everything except Theil L
  and the Atkinson index at 1 or more. They stopped, or gave `NA`.

- [`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md)
  returns `NA` with a warning when the lower percentile is zero or
  negative, and so does
  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md).
  The example in
  [`?iq_compare`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
  gave a P90/P10 of -95.

- `iq_percentile_ratio(upper = 0.9, lower = 0.1)` stops, because
  percentiles run from 0 to 100. It returned P0.9 over P0.1.

- Percentiles are the inverse of the weighted distribution function,
  averaged where it is flat (type 2 in
  [`stats::quantile()`](https://rdrr.io/r/stats/quantile.html)). The
  median of 1, 2, 3 was 1.5 and is now 2. On the sample data P90/P10
  goes from 7.828 to 7.825 and P80/P20 from 3.921 to 3.918.

- [`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md)
  works for any `epsilon`. It returned `-Inf` for very high values.

- [`iq_theil()`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md)
  and
  [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md)
  stop when `index` is so high that the result is too large to store.
  They returned `Inf`.

- Equal incomes give exactly 0. Rounding made some results slightly
  negative.

- [`iq_sample_data()`](https://charlescoverdale.github.io/inequality/reference/iq_sample_data.md)
  has unequal weights. They were all 1. The incomes are the same.

- Rows with a weight of zero are left out and no longer count as people.

### Fixes

- Wrong input stops at once, with a message that names the argument:
  infinite incomes, `level = 95`, `R = 5`, `ci = NA`, breaks that
  repeat, and a missing or negative `index`. Some of these gave raw R
  errors and some gave numbers.

- [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md)
  accepts a factor for `group`, as documented. Printed group names
  appear as typed: one with braces was run as R code.

- [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  accepts breaks that miss 1 by a rounding error, such as
  `cumsum(rep(0.1, 10))`.

- [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  names small parts correctly. With breaks at 0.99 and 0.999 the last
  two were called “Top 1%” and “Top 0%”.

- Printed intervals show their own level.
  [`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md)
  always said 95%.

- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) for a Lorenz
  curve accepts its own title and axis labels, and draws the grid behind
  the curve.

- The help pages have been rewritten. Several statements were wrong:
  that generalised entropy with an alpha above 1 is highly sensitive to
  low incomes (it is high ones), that the Palma ratio of an equal
  distribution is 0.625 (it is 0.25), and that
  [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  returns a top 10% row. Version 0.2.2 credits its jackknife standard
  error to Davidson (2009), who advises against the jackknife. Two older
  entries below are wrong too: the one for 0.1.0 gives the same credit,
  and the one for 0.2.0 says that the Gini of Raffinetti and others runs
  from -1 to 1 (it is from 0 to 1).

- The package now declares rlang. Its error messages needed it, and
  installing cli does not bring it in.

## inequality 0.2.2

CRAN release: 2026-12-05

### `iq_kakwani()` now returns the Reynolds-Smolensky index it names

`reynolds_smolensky` was computed as the pre-tax Gini minus the post-tax
Gini. That is the redistributive effect, not the Reynolds-Smolensky
index, which is the pre-tax Gini minus the concentration coefficient of
post-tax income ranked by pre-tax income, and equals `t K / (1 - t)`.
The two differ by the Atkinson-Plotnick reranking term. They coincide
when the tax leaves the income ranking unchanged, which covers most
smooth progressive schedules. Where the tax reorders households, earlier
versions understated the Reynolds-Smolensky index by the amount of
reranking.

`reynolds_smolensky` now holds the index proper. Three new elements
report the decomposition: `redistributive_effect` (pre-tax Gini minus
post-tax Gini, the value the old field held), `reranking`, and
`concentration_post`. `ci = TRUE` adds `re_ci`, an interval on the
redistributive effect, beside `rs_ci`. Code that wanted the Gini
difference should switch to `redistributive_effect`.

When taxes and transfers net to zero the Kakwani index is undefined and
stays `NA`, but the Reynolds-Smolensky index is now computed rather than
reported as zero.

## inequality 0.2.1

CRAN release: 2026-11-01

Patch release. One fix, to a side effect rather than to any returned
value.

[`iq_sample_data()`](https://charlescoverdale.github.io/inequality/reference/iq_sample_data.md)
called `set.seed(42L)` and did not restore the previous state, so
calling it reseeded the caller’s random stream. Anyone who ran
[`iq_sample_data()`](https://charlescoverdale.github.io/inequality/reference/iq_sample_data.md)
to get a demonstration data frame found every subsequent random draw in
their session silently reset to a fixed sequence, which quietly breaks
reproducibility for the analysis around it. The seed now applies for the
duration of the call only and `.Random.seed` is restored on exit.

The generated data is unchanged: a given `type` still returns exactly
the same values, and now does so regardless of the caller’s own seed. No
inequality measure returns a different number as a result of this
release.

## inequality 0.2.0

CRAN release: 2026-09-08

This release responds to feedback from Frank Cowell and Emmanuel
Flachaire (personal communication, 1 May 2026) on the v0.1.0 release.
Two gaps were flagged: confidence intervals were available only for the
Gini, and the package rejected non-positive values for the Gini and the
top shares. A follow-up internal audit produced several smaller fixes
that ship together.

### Confidence intervals on every inequality measure

Bootstrap confidence intervals are now available on every inequality
function via `ci = TRUE`. Each function gains `ci`, `R`, and `level`
arguments matching the existing Gini API. Results are returned in
`ci_lower`, `ci_upper`, and `se` fields on the output object and shown
by the print method.

Functions extended:
[`iq_theil()`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md),
[`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md),
`iq_sgini()`,
[`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md),
`iq_hoover()`, `iq_kolm()`,
[`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md),
`iq_polarisation()`,
[`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md),
`iq_concentration()`, `iq_kakwani()`, and
[`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md).

The bootstrap uses probability-proportional resampling, so survey
weights flow through to the variance, not just the point estimate.

### `iq_compare()` runs one bootstrap loop, propagates CIs to every row

When `ci = TRUE`,
[`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
now runs a single resample loop and attaches `ci_lower` and `ci_upper`
columns to every row of the table. The old `gini_ci` field is removed.
The table now also covers S-Gini, Kolm, and Wolfson (12 measures, up
from 9).

### Negative values are now supported via `negatives = "keep"`

Functions that are mathematically defined for distributions containing
negative values now accept `negatives = c("error", "keep")`, with
`"error"` as the default for back-compatibility. With
`negatives = "keep"`:

- [`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md)
  and `iq_sgini()` permit negatives; the index is still computed by the
  standard formula but is no longer bounded in \[0, 1\]. The print
  method emits a note when the input contains negatives.
- [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  permits negatives; segment shares may fall outside \[0, 1\] and a
  warning is issued. If total income is non-positive, the function
  returns `NA` shares with a warning.
- [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md),
  `iq_hoover()`, and `iq_polarisation()` similarly accept negatives.

`iq_kolm()` already worked for negative values and is unchanged.

[`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md)
and
[`iq_theil()`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md)
continue to require strictly positive values: they involve `log(x)` or
`x^(1 - epsilon)` for which the formula is mathematically undefined at
zero or below. The error message now documents this explicitly.

### Bug fixes

- `iq_kakwani()` no longer takes the absolute value of post-tax income
  before computing the post-tax Gini. Households whose post-tax income
  is negative are now reflected honestly in the Reynolds-Smolensky
  index.
- [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md)
  and `iq_polarisation()` now warn rather than abort when the relevant
  denominator is non-positive (returning `NA`).
- The standard Gini now returns `NA` (with a warning) when the
  population mean is non-positive. Previously the function returned `0`
  when `mu == 0`, which conflated “perfect equality” with “undefined”.
  With `negatives = "keep"` set, the user is pointed at
  `normalised = TRUE` for the Raffinetti et al. (2017) bounded variant.
- The Watts poverty index drops observations with `x = 0` from the Watts
  sum (since `log(line / 0)` diverges) and emits a one-time warning. FGT
  measures and the Sen index continue to include all poor observations.
- [`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md)
  now warns when the lower percentile is negative, since the resulting
  ratio sign-flips and has no inequality interpretation.
- The error message for measures that require strictly positive input
  (Theil, Atkinson, decompose, growth_incidence) no longer suggests
  setting `negatives = "keep"`, which those wrappers do not expose.
  Instead the message points the user at measures that admit zero or
  negative support.

### New features (audit follow-up)

- [`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md)
  gains a `normalised` flag implementing the Raffinetti, Siletti and
  Vernizzi (2017) Gini variant, which is bounded in \[-1, 1\] for
  distributions containing negative values.
- [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md)
  gains a `negatives` argument. With `negatives = "keep"` it permits
  zero or negative input and returns `NA` for the Theil and Atkinson
  rows (which are mathematically undefined for non-positive values),
  while still computing Gini, S-Gini, Kolm, Wolfson, Hoover, Palma and
  percentile-ratio rows.
- `iq_concentration()` gains a `correction = "wagstaff"` option for the
  Wagstaff (2005) normalised concentration index, alongside the existing
  Erreygers (2009) correction.
- [`?iq_theil`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md)
  now documents the convention difference vs the legacy `ineq` package
  (`ineq::Theil(x, parameter = 0)` corresponds to GE(1) / Theil T here,
  not to GE(0) / Theil L).
- New `tests/testthat/test-axioms.R` locks in scale invariance, Kolm
  translation invariance, Pigou-Dalton transfer principle, anonymity,
  parameter monotonicity, decomposition exactness, the Erreygers and
  Wagstaff bounds, and bootstrap nominal coverage.
- New `tests/testthat/test-cross-package.R` cross-checks Gini, Theil,
  and Atkinson values against the legacy `ineq` package on a fixed seed.
  Skipped when `ineq` is not installed and on CRAN.

### Acknowledgements

Thanks to Frank Cowell and Emmanuel Flachaire for the careful read and
the two-line list of gaps.

## inequality 0.1.0

CRAN release: 2026-04-20

- Initial release.

### Inequality indices

- Gini coefficient with bootstrap or asymptotic (jackknife) confidence
  intervals via
  [`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md),
  following Davidson (2009).
- Extended S-Gini family with adjustable inequality aversion parameter
  via `iq_sgini()`, following Donaldson and Weymark (1980).
- Theil T (GE(1)), mean log deviation (GE(0)), and general GE(alpha) via
  [`iq_theil()`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md),
  following Theil (1967) and Shorrocks (1980).
- Atkinson index with inequality aversion parameter via
  [`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md).
- Kolm absolute inequality index via `iq_kolm()`.
- Palma ratio (top 10% / bottom 40% income shares) via
  [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md).
- Hoover index (Robin Hood / Pietra index) via `iq_hoover()`.
- Percentile ratios (P90/P10, P80/P20, custom) via
  [`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md).

### Distribution and decomposition

- Lorenz curve with base graphics plot method via
  [`iq_lorenz()`](https://charlescoverdale.github.io/inequality/reference/iq_lorenz.md).
- Between-within group decomposition for the generalised entropy family
  via
  [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md),
  following Bourguignon (1979).
- Income share tabulation (bottom 50%, middle 40%, top 10%, top 1%) via
  [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md).
- Concentration index for health inequality with optional
  Erreygers (2009) correction via `iq_concentration()`.
- Wolfson bipolarisation index via `iq_polarisation()`.

### Poverty

- Foster-Greer-Thorbecke poverty measures (headcount, gap, severity),
  Sen index, and Watts index via
  [`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md).
- Growth incidence curve with plot method via `iq_growth_incidence()`,
  following Ravallion and Chen (2003).

### Fiscal

- Kakwani progressivity index and Reynolds-Smolensky redistribution
  index via `iq_kakwani()`.

### Utilities

- Side-by-side comparison of all major indices via
  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md).
- All functions accept optional survey weights.
