# Deconvolve one window

Extracts the window's MS matrix and FID, estimates the rank, builds FID
constraints, fits by MCR-ALS and assembles components.

## Usage

``` r
process_window(window, exp, fid_integration = NULL)
```

## Arguments

- window:

  A one-row data frame such as a row of
  [`detect_fid_windows()`](https://pbulsink.github.io/moosaic/reference/detect_fid_windows.md),
  or a list with `start_rt`, `end_rt` and optional `window_id` and
  `has_shoulder`. When `has_shoulder` is `TRUE`,
  [`estimate_rank()`](https://pbulsink.github.io/moosaic/reference/estimate_rank.md)
  always runs parallel analysis, since an unresolved shoulder is easily
  outvoted by the cheaper rank methods.

- exp:

  A `gcms_fid_exp` object, ideally after
  [`align_detectors()`](https://pbulsink.github.io/moosaic/reference/align_detectors.md).

- fid_integration:

  `"vertical_drop"` (integrate the original FID between resolved
  boundaries down to zero, sharing unresolved peaks by fitted profiles)
  or `"als_share"` (legacy scan-share integration within the window's
  ownership core). `NULL` uses `moosaic.fid_integration_method`.

## Value

A list of `moosaic_component` objects. A flat background component is
added last when `moosaic.background_component` is `TRUE`. Windows too
degenerate to fit yield an empty list instead of an error: no MS signal
inside the `moosaic.mz_min`/`moosaic.mz_max` range (message of class
`no_signal`), or fewer scans or m/z columns than the rank the fit needs
(class `degenerate_window`;
[`ALS::als()`](https://rdrr.io/pkg/ALS/man/als.html) cannot handle the
exact-zero residuals such fits produce).

## Details

The number of FID-seeded columns is capped at the number of resolvable
FID peaks
([`.rank_fid()`](https://pbulsink.github.io/moosaic/reference/dot-rank_fid.md)),
plus one when the window has a flagged shoulder, plus
`moosaic.window_split_extra` (default 0). This stops the FID being cut
at arbitrary midpoints to reach a high rank vote, which produced
same-compound duplicates. Set the option to `NULL` to restore the
uncapped behaviour.

When `moosaic.peak_detection_signals` is `"both"`, components are also
perceived from co-apexing ion chromatograms
([`.ms_component_perception()`](https://pbulsink.github.io/moosaic/reference/dot-ms_component_perception.md)).
Those not explained by an FID-derived column are added as extra ALS
columns seeded with their model-ion chromatogram
([`.add_ms_seeds()`](https://pbulsink.github.io/moosaic/reference/dot-add_ms_seeds.md),
at most `moosaic.ms_perception_max_seeds`), and their spectra are taken
from the model-ion peak shape
([`.model_peak_spectrum()`](https://pbulsink.github.io/moosaic/reference/dot-model_peak_spectrum.md)).
Their FID area is apportioned by ALS scan shares like any other
component. With `"fid-only"` (default) only FID-derived columns are
fitted.

Vertical-drop areas use the whole resolved FID peak even when its bounds
extend beyond the fitting interval. No valley-connecting baseline or
tangent skim is subtracted. Any instrument baseline offset or drift must
be corrected separately.
[`deconvolve_run()`](https://pbulsink.github.io/moosaic/reference/deconvolve_run.md)
assigns areas after all windows are fitted so unresolved components
across cores share area once.

## Examples

``` r
if (FALSE) { # \dontrun{
process_window(list(start_rt = 5, end_rt = 5.2), exp)
} # }
```
