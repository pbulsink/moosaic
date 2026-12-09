# Specify a response calibration table

Sets `moosaic.calibration_table` so that
[`quantify()`](https://pbulsink.github.io/moosaic/reference/quantify.md)
and
[`process_sample()`](https://pbulsink.github.io/moosaic/reference/process_sample.md)
use an external, compound-type-matched calibration by default. Validates
the file by parsing it with
[`read_calibration_table()`](https://pbulsink.github.io/moosaic/reference/read_calibration_table.md).

## Usage

``` r
specify_calibration_table(path)
```

## Arguments

- path:

  Character; path to the calibration `.csv` file.

## Value

Invisibly, the new path setting.

## Examples

``` r
if (FALSE) { # \dontrun{
  specify_calibration_table("caltable.csv")
} # }
```
