# Integrate FID components with vertical drops at resolved peak boundaries

Integrate FID components with vertical drops at resolved peak boundaries

## Usage

``` r
.integrate_fid_components(
  components,
  fid,
  peaks = NULL,
  call = rlang::caller_env()
)
```

## Arguments

- components:

  List of fitted `moosaic_component` objects.

- fid:

  Original, unsmoothed FID trace with numeric `rt` and `intensity`.

- peaks:

  Resolved peak table with `apex_rt`, `start_rt` and `end_rt`. `NULL`
  detects peaks on the whole FID without splitting shoulders.

- call:

  Call environment for errors.

## Value

`components` with updated `area_fid` and `fid_ms_ratio`. Background
components are unchanged.

## Details

Integration uses the original FID sampling grid and a zero baseline, not
a line joining elevated valleys or a tangent skim. Overlapping resolved
intervals share the lowest detection-copy point between their apexes.
Component apexes are assigned to the nearest resolved apex within a
containing interval, or the nearest resolved apex if none contains them.
Only peaks with assigned components are integrated. Multiple components
within a resolved peak share its entire area using interpolated
fitted-profile proportions. At points where every profile is zero,
proportions are interpolated from supported points and extended
constantly at the tails; a wholly unsupported allocation aborts. Fit
ownership cores do not limit the integration interval. The input FID is
never changed; any instrument offset or drift must be corrected
separately before processing. Automatically detected bounds are refined
on a smoothed copy with a whole-trace morphological opening removed.
This envelope is used only to locate bounds, avoiding broad-peak erosion
by the short detection baseline window; it is never subtracted from
integrated intensities.
