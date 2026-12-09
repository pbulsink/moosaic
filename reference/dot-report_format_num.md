# Format a number for report tables

Format a number for report tables

## Usage

``` r
.report_format_num(x)
```

## Arguments

- x:

  A numeric vector.

## Value

A character vector the length of `x`: values of 100 or more are rounded
to whole numbers; smaller values get 3 significant figures with at most
3 decimal places (e.g. `16545`, `25.2`, `0.324`, `0.001`). Non-zero
values below 0.001 render as `"<0.001"`; `NA` stays `NA`.
