# Made-up incomes for examples

Returns 1,000 invented incomes with survey weights, to try the functions
on.

## Usage

``` r
iq_sample_data(type = c("income", "grouped"))
```

## Arguments

- type:

  `"income"` (the default) or `"grouped"`.

## Value

A data frame with 1,000 rows. `"income"` has columns `income` and
`weight`, with a median income of about 36,000 and a mean of about
49,000. `"grouped"` also has `group`: A, B or C, with different average
incomes.

## Details

The weights are the number of people each row stands for. As in many
real surveys, richer people are less likely to answer, so those who do
stand for more people. Leaving the weights out therefore overstates
poverty: 23.5% of the `"income"` rows are below 20,000, but only 18.1%
of the people they stand for.

The same data come back every time, under R's default random number
generator. Your own random numbers are left as they were.

## Examples

``` r
head(iq_sample_data("income"))
#>      income weight
#> 1 108745.63   1548
#> 2  23115.10   1200
#> 3  48557.44   1379
#> 4  60251.94   1371
#> 5  50182.15   1326
#> 6  33359.58   1189
head(iq_sample_data("grouped"))
#>     income group weight
#> 1 61241.18     A   1352
#> 2 19171.52     A   1140
#> 3 33452.34     A   1235
#> 4 39329.00     A   1217
#> 5 34288.35     A   1184
#> 6 25243.53     A   1107
```
