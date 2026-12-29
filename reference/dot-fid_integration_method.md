# Resolve the configured FID integration method

Resolve the configured FID integration method

## Usage

``` r
.fid_integration_method(method = NULL, call = rlang::caller_env())
```

## Arguments

- method:

  `"vertical_drop"` or `"als_share"`; `NULL` uses
  `moosaic.fid_integration_method`.

- call:

  Call environment for errors.

## Value

A single validated method name.

## Details

The default is vertical-drop integration; ALS scan shares retain the
previous core-only integration behaviour.
