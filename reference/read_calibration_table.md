# Read a response calibration table

Reads the wide CSV calibration export used by the method: one row per
calibration target with `Target`, `Synonyms`, `Type`, `RT`, `RI`,
`Carbon`, `Hydrogen`, `Oxygen` columns plus, per concentration level, a
`{level}Conc` and `{level}Resp` column pair (e.g.
`1000Conc`/`1000Resp`). Zero-level columns may be named `0 Point` and
`0R Point`.

## Usage

``` r
read_calibration_table(path)
```

## Arguments

- path:

  Path to the `.csv` file.

## Value

A list with two tibbles. `targets` has one row per target: `target`,
`synonyms`, `type` (`"hydrocarbon"` or `"oxygenate"`), `rt`, `ri`,
`carbon`, `hydrogen` and `oxygen`, in the same shape as the built-in
`calibration_targets` table. `points` is the long-form
concentration/response table with `target`, `level`, `conc` and `resp`,
one row per non-zero calibration point, ready for the calibration-curve
fitter used by
[`quantify()`](https://pbulsink.github.io/moosaic/reference/quantify.md).

## Details

Points with a zero, missing or non-positive concentration or response
are treated as below detection and excluded. Aborts when the file is
missing, required columns are absent, or no `{level}Conc` /
`{level}Resp` column pairs are found.

## See also

[`quantify()`](https://pbulsink.github.io/moosaic/reference/quantify.md)
for how the table is used; the table is passed to
[`process_sample()`](https://pbulsink.github.io/moosaic/reference/process_sample.md)
or
[`quantify()`](https://pbulsink.github.io/moosaic/reference/quantify.md)
as `cal_table`, or registered session-wide with
[`specify_calibration_table()`](https://pbulsink.github.io/moosaic/reference/specify_calibration_table.md).

## Examples

``` r
if (FALSE) { # \dontrun{
cal <- read_calibration_table("caltable.csv")
res <- process_sample("run.ms", "run.ch", info, cal_table = cal)
} # }
```
