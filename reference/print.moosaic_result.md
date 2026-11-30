# Print a moosaic_result object

Print a moosaic_result object

## Usage

``` r
# S3 method for class 'moosaic_result'
print(x, ...)
```

## Arguments

- x:

  A `moosaic_result` object, at any stage of the pipeline.

- ...:

  Additional arguments (unused).

## Value

Invisibly, x.

## Details

The header reflects the furthest completed pipeline stage, tracked in
the `stage` attribute: `deconvolved` (after
[`deconvolve_run()`](https://pbulsink.github.io/moosaic/reference/deconvolve_run.md)),
`identified` (after
[`identify_components()`](https://pbulsink.github.io/moosaic/reference/identify_components.md)),
`quantified` (after
[`quantify()`](https://pbulsink.github.io/moosaic/reference/quantify.md))
and `summarised` (after
[`summarize_report()`](https://pbulsink.github.io/moosaic/reference/summarize_report.md)).
Later stages add their own section of headline numbers.
