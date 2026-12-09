# Read a CSV-format RI calibration file

Parses the CSV export of a column RI calibration: a header row followed
by one reference per row with columns `Carbon`, `Hydrogen`, `Oxygen`,
`Time` (retention time, min), `RI` and `Type` (compound name). Extra
columns, including a `Curve:` polynomial row embedded in the header, are
ignored.

## Usage

``` r
.read_ri_cal_csv(path, call = rlang::caller_env())
```

## Arguments

- path:

  Path to the `.csv` file.

## Value

A tibble with `rt` and `ri` (numeric) and `name`.

## Details

Rows with missing or non-numeric `Time` or `RI` are dropped. The result
is sorted by retention time. Aborts when the required columns are
absent, no `Time`/`RI` value is numeric, or fewer than two usable rows
remain.
