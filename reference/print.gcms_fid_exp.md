# Print a gcms_fid_exp object

Print a gcms_fid_exp object

## Usage

``` r
# S3 method for class 'gcms_fid_exp'
print(x, ...)
```

## Arguments

- x:

  A `gcms_fid_exp` object.

- ...:

  Additional arguments (unused).

## Value

Invisibly, x.

## Details

The header reflects the processing stage: a freshly read experiment
reports "raw", and one passed through
[`align_detectors()`](https://pbulsink.github.io/moosaic/reference/align_detectors.md)
reports "aligned" with the estimated detector delay, engine and score.
