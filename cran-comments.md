# CRAN submission comments: inequality 0.2.2

## Reason for this submission

A correctness fix to one returned value, so this follows 0.2.1
(published 2026-11-01) sooner than usual.

`iq_kakwani()` returned an element named `reynolds_smolensky` that held
the pre-tax Gini minus the post-tax Gini. That quantity is the
redistributive effect, not the Reynolds-Smolensky index, which ranks
post-tax income by pre-tax income: the pre-tax Gini minus the
concentration coefficient of post-tax income, equal to t K / (1 - t).
The two differ by the Atkinson-Plotnick reranking term, so for any tax
that reorders households 0.2.1 reported an understated value under the
index's name.

`reynolds_smolensky` now holds the index. The old quantity keeps its own
element, `redistributive_effect`, alongside new `reranking` and
`concentration_post` elements, and `ci = TRUE` adds an interval on the
redistributive effect. Tests check the t K / (1 - t) identity, equality
with the redistributive effect when there is no reranking, and a
hand-computed example with reranking.

No other function changes.

## R CMD check results

0 errors | 0 warnings | 0 notes

Local check: macOS (arm64), R 4.5.2, `R CMD check --as-cran
--run-donttest` with the remote incoming checks enabled.

## Downstream dependencies

None.
