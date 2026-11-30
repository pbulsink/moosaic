# Spectrum of a component from its model-ion peak shape

AMDIS-style spectrum extraction: around the apex, every ion chromatogram
is regressed on the model-ion profile plus a linear background, and the
coefficient on the model profile is that ion's abundance in the
component.

## Usage

``` r
.model_peak_spectrum(
  D,
  apex,
  model_ion,
  half_width = 4L,
  call = rlang::caller_env()
)
```

## Arguments

- D:

  Numeric matrix, scans x m/z, with m/z column names.

- apex:

  Numeric; apex position as a (fractional) scan index.

- model_ion:

  Numeric; m/z of the model ion (must be a column of `D`).

- half_width:

  Integer; scans either side of the apex to use.

- call:

  Call environment for errors.

## Value

Named numeric vector, one value per column of `D`, non-negative with a
maximum of 1.

## Details

Ions that rise and fall with the model ion receive their share of
abundance; ions from an overlapping component with a shifted apex
correlate poorly with the model shape and fall towards zero, and
constant or sloping signals are absorbed by the background terms.
