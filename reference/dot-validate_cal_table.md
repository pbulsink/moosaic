# Validate a calibration table object

Validate a calibration table object

## Usage

``` r
.validate_cal_table(cal_table, arg = "cal_table", call = rlang::caller_env())
```

## Arguments

- cal_table:

  `NULL` or a list with `targets` and `points` tibbles, as returned by
  [`read_calibration_table()`](https://pbulsink.github.io/moosaic/reference/read_calibration_table.md).

- arg:

  Argument name used in error messages.

- call:

  Call environment for errors.

## Value

`cal_table`, invisibly. Aborts with class
`moosaic-error-bad_calibration` when the structure does not match.
