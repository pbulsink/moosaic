# Add MS-perceived components to FID-derived initial profiles

Components found by
[`.ms_component_perception()`](https://pbulsink.github.io/moosaic/reference/dot-ms_component_perception.md)
that no FID-derived column already accounts for are added to `C0`,
seeded with their model-ion chromatogram.

## Usage

``` r
.add_ms_seeds(
  C0,
  D,
  perceived,
  background_col = NA_integer_,
  tolerance = 1,
  max_seeds = Inf
)
```

## Arguments

- C0:

  Numeric matrix, scans x columns, from
  [`build_constraints()`](https://pbulsink.github.io/moosaic/reference/build_constraints.md).

- D:

  Numeric matrix, scans x m/z, with m/z column names.

- perceived:

  Tibble from
  [`.ms_component_perception()`](https://pbulsink.github.io/moosaic/reference/dot-ms_component_perception.md).

- background_col:

  Integer index of the background column in `C0`, or `NA` when there is
  none.

- tolerance:

  Numeric; a perceived apex within this many scans of an existing column
  apex counts as explained.

- max_seeds:

  Maximum number of columns to add.

## Value

A list with `C0` (the input with added columns, columns max 1,
background column still last), `n_added` (integer) and `seeds` (the
added rows of `perceived`, with their `column` index in the new `C0`).

## Details

Within each existing column's half-maximum span, the perceived component
nearest that column's apex is taken to be the one it models; the others
in the span are unexplained. Unexplained components are added in order
of model-ion intensity. A seed is the model-ion chromatogram, trimmed to
the contiguous region around its apex that stays above 1% of the apex
height.
