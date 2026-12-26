# Changelog

## inequality (development version)

### Bug fixes

These came from an audit of every exported function against independent
calculations. The Gini, Theil, Atkinson, Kolm, Hoover, Palma and poverty
point estimates were correct and have not changed, apart from the edge
cases below.

- [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  takes shares from the interpolated Lorenz curve. **Results change**:
  rounding error left out the richest person for about half of all
  sample sizes, so shares did not add to 1. On the sample data the top
  1% share was 6.6% and is now 7.3%. A person at a threshold is now
  split between the two segments, and the order of tied rows no longer
  matters.

- Bootstrap intervals with `weights` draw people with equal probability
  and keep their weights, in every function with a `ci` argument.
  **Results change**: people were drawn in proportion to their weight,
  which left out the variation that weights add, so intervals were too
  narrow. In a simulation with 300 people and log-normal weights, 95%
  intervals for the Gini covered the true value 72% of the time and now
  do so 89% of the time. With weights of 1 or 4 the figures are 88% and
  93%. Intervals without weights are the same as before. The help says
  that weights are treated as sampling weights and that strata and
  clusters are not accounted for.

- [`iq_growth_incidence()`](https://charlescoverdale.github.io/inequality/reference/iq_growth_incidence.md)
  measures growth at the percentile it reports. **Results change**:
  growth was taken at the top of each bin but labelled with the
  midpoint, so the last point was the growth of the single highest
  income. On the sample panel, growth at percentile 97.5 was 5.8% and is
  now 7.7%. The print method names the percentile and the width of the
  bin, instead of calling every end bin a decile.

- [`iq_concentration()`](https://charlescoverdale.github.io/inequality/reference/iq_concentration.md)
  and
  [`iq_kakwani()`](https://charlescoverdale.github.io/inequality/reference/iq_kakwani.md)
  give units with the same rank their weighted average rank. **Results
  change** when the ranking variable has ties: the concentration index,
  Kakwani index, Reynolds-Smolensky index and reranking depended on the
  order of the rows.

- [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md)
  accepts a factor for `group`, as documented. With `na.rm = TRUE` it
  removes the same rows from `group` as from `x`. **Results change** in
  that case: group labels moved by a row for each missing income, so
  group means were wrong and the components were `NA`. A missing group
  now stops, or is removed with `na.rm = TRUE`.

- `iq_concentration(correction = "wagstaff")` is right when the lower
  bound is not zero. **Results change** in that case: a score on a scale
  of 20 to 80 gave 0.259 and now gives 0.431, the same as the score
  rescaled to 0 to 1.

- [`iq_concentration()`](https://charlescoverdale.github.io/inequality/reference/iq_concentration.md)
  stops if `x` has values outside `bounds` when a correction is used.
  Leaving `bounds` at 0 to 1 for a score of 20 to 80 used to give an
  Erreygers index of 26.

- [`iq_sgini()`](https://charlescoverdale.github.io/inequality/reference/iq_sgini.md)
  is exact for every `delta`. **Results change** in small samples unless
  `delta` is 2: five equal incomes gave 0.033 with `delta = 5` and now
  give 0. With 1000 observations the change is under 0.000001.

- Percentiles are the inverse of the weighted distribution function,
  averaged where it is flat (type 2 in
  [`stats::quantile()`](https://rdrr.io/r/stats/quantile.html)).
  **Results change** for
  [`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md),
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md),
  [`iq_growth_incidence()`](https://charlescoverdale.github.io/inequality/reference/iq_growth_incidence.md)
  and the matching rows of
  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md):
  the median of 1, 2, 3 was 1.5 and is now 2. Whole number weights now
  agree with repeated rows. The change is small in large samples. On the
  sample data P90/P10 goes from 7.828 to 7.825 and P80/P20 from 3.921 to
  3.918, and the Wolfson index changes by 0.000005.

- [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  names small segments correctly. With breaks at 0.99 and 0.999 the last
  two were called “Top 1%” and “Top 0%”, and are now “P99-P99.9” and
  “Top 0.1%”.

- `iq_gini(method = "asymptotic")` is as fast as the help says. It
  recomputed the Gini once per person, so with 5,000 incomes it took
  over twice as long as the default bootstrap. It now needs one sort:
  100,000 incomes take a fraction of a second. The intervals are the
  same.

- Printed intervals show their own level.
  [`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md)
  always said 95%, and 97.5% was rounded to 98% everywhere.

- [`iq_hoover()`](https://charlescoverdale.github.io/inequality/reference/iq_hoover.md)
  and
  [`iq_concentration()`](https://charlescoverdale.github.io/inequality/reference/iq_concentration.md)
  return `NA` with a warning where the index is undefined. **Results
  change**: they returned 0 when the mean was zero, and
  [`iq_hoover()`](https://charlescoverdale.github.io/inequality/reference/iq_hoover.md)
  returned a number when it was negative.
  [`iq_gini()`](https://charlescoverdale.github.io/inequality/reference/iq_gini.md),
  [`iq_sgini()`](https://charlescoverdale.github.io/inequality/reference/iq_sgini.md),
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md),
  [`iq_kakwani()`](https://charlescoverdale.github.io/inequality/reference/iq_kakwani.md)
  and
  [`iq_lorenz()`](https://charlescoverdale.github.io/inequality/reference/iq_lorenz.md)
  now warn as well when they return `NA`.

- [`print()`](https://rdrr.io/r/base/print.html) for
  [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md)
  shows group names as typed. A name with braces was run as R code or
  stopped the print.

- Rows with zero weight no longer cause a warning in
  [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md)
  and
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md),
  an error in
  [`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md)
  or `NA` in
  [`iq_decompose()`](https://charlescoverdale.github.io/inequality/reference/iq_decompose.md).
  Weights that are all zero stop with a clear message.

- [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md),
  [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  and
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md)
  interpolate the Lorenz curve from the origin. **Results change** only
  if the poorest row stands for more people than the threshold being
  measured.

- [`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md)
  and
  [`iq_lorenz()`](https://charlescoverdale.github.io/inequality/reference/iq_lorenz.md)
  no longer suggest a `negatives` argument, which they do not have.

- Help pages:
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md)
  says that its scale is half that of Wolfson (1994), so multiply by 2
  to compare with software that uses that scale.
  [`iq_growth_incidence()`](https://charlescoverdale.github.io/inequality/reference/iq_growth_incidence.md)
  no longer promises annualised growth. The Palma ratio of an equal
  distribution is 0.25, not 0.625.
  [`iq_sample_data()`](https://charlescoverdale.github.io/inequality/reference/iq_sample_data.md)
  says that its values depend on R’s default random number generator.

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
[`iq_sgini()`](https://charlescoverdale.github.io/inequality/reference/iq_sgini.md),
[`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md),
[`iq_hoover()`](https://charlescoverdale.github.io/inequality/reference/iq_hoover.md),
[`iq_kolm()`](https://charlescoverdale.github.io/inequality/reference/iq_kolm.md),
[`iq_percentile_ratio()`](https://charlescoverdale.github.io/inequality/reference/iq_percentile_ratio.md),
[`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md),
[`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md),
[`iq_concentration()`](https://charlescoverdale.github.io/inequality/reference/iq_concentration.md),
[`iq_kakwani()`](https://charlescoverdale.github.io/inequality/reference/iq_kakwani.md),
and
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
  and
  [`iq_sgini()`](https://charlescoverdale.github.io/inequality/reference/iq_sgini.md)
  permit negatives; the index is still computed by the standard formula
  but is no longer bounded in \[0, 1\]. The print method emits a note
  when the input contains negatives.
- [`iq_shares()`](https://charlescoverdale.github.io/inequality/reference/iq_shares.md)
  permits negatives; segment shares may fall outside \[0, 1\] and a
  warning is issued. If total income is non-positive, the function
  returns `NA` shares with a warning.
- [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md),
  [`iq_hoover()`](https://charlescoverdale.github.io/inequality/reference/iq_hoover.md),
  and
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md)
  similarly accept negatives.

[`iq_kolm()`](https://charlescoverdale.github.io/inequality/reference/iq_kolm.md)
already worked for negative values and is unchanged.

[`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md)
and
[`iq_theil()`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md)
continue to require strictly positive values: they involve `log(x)` or
`x^(1 - epsilon)` for which the formula is mathematically undefined at
zero or below. The error message now documents this explicitly.

### Bug fixes

- [`iq_kakwani()`](https://charlescoverdale.github.io/inequality/reference/iq_kakwani.md)
  no longer takes the absolute value of post-tax income before computing
  the post-tax Gini. Households whose post-tax income is negative are
  now reflected honestly in the Reynolds-Smolensky index.
- [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md)
  and
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md)
  now warn rather than abort when the relevant denominator is
  non-positive (returning `NA`).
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
- [`iq_concentration()`](https://charlescoverdale.github.io/inequality/reference/iq_concentration.md)
  gains a `correction = "wagstaff"` option for the Wagstaff (2005)
  normalised concentration index, alongside the existing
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
  via
  [`iq_sgini()`](https://charlescoverdale.github.io/inequality/reference/iq_sgini.md),
  following Donaldson and Weymark (1980).
- Theil T (GE(1)), mean log deviation (GE(0)), and general GE(alpha) via
  [`iq_theil()`](https://charlescoverdale.github.io/inequality/reference/iq_theil.md),
  following Theil (1967) and Shorrocks (1980).
- Atkinson index with inequality aversion parameter via
  [`iq_atkinson()`](https://charlescoverdale.github.io/inequality/reference/iq_atkinson.md).
- Kolm absolute inequality index via
  [`iq_kolm()`](https://charlescoverdale.github.io/inequality/reference/iq_kolm.md).
- Palma ratio (top 10% / bottom 40% income shares) via
  [`iq_palma()`](https://charlescoverdale.github.io/inequality/reference/iq_palma.md).
- Hoover index (Robin Hood / Pietra index) via
  [`iq_hoover()`](https://charlescoverdale.github.io/inequality/reference/iq_hoover.md).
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
  Erreygers (2009) correction via
  [`iq_concentration()`](https://charlescoverdale.github.io/inequality/reference/iq_concentration.md).
- Wolfson bipolarisation index via
  [`iq_polarisation()`](https://charlescoverdale.github.io/inequality/reference/iq_polarisation.md).

### Poverty

- Foster-Greer-Thorbecke poverty measures (headcount, gap, severity),
  Sen index, and Watts index via
  [`iq_poverty()`](https://charlescoverdale.github.io/inequality/reference/iq_poverty.md).
- Growth incidence curve with plot method via
  [`iq_growth_incidence()`](https://charlescoverdale.github.io/inequality/reference/iq_growth_incidence.md),
  following Ravallion and Chen (2003).

### Fiscal

- Kakwani progressivity index and Reynolds-Smolensky redistribution
  index via
  [`iq_kakwani()`](https://charlescoverdale.github.io/inequality/reference/iq_kakwani.md).

### Utilities

- Side-by-side comparison of all major indices via
  [`iq_compare()`](https://charlescoverdale.github.io/inequality/reference/iq_compare.md).
- All functions accept optional survey weights.
