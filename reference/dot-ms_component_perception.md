# Perceive components from co-apexing ion chromatograms

AMDIS-style component perception: every m/z chromatogram in a window is
scanned for apexes above its own noise level, and ions whose apexes
coincide (within `tolerance` scans) and share a peak shape are grouped
into one component.

## Usage

``` r
.ms_component_perception(
  D,
  rt,
  min_ions = 3L,
  snr = 10,
  tolerance = 1,
  min_shape = 0.9,
  smooth = 5L,
  call = rlang::caller_env()
)
```

## Arguments

- D:

  Numeric matrix, scans x m/z, with m/z column names (see
  [`extract_ms_matrix()`](https://pbulsink.github.io/moosaic/reference/extract_ms_matrix.md)).

- rt:

  Numeric vector of scan retention times, one per row of `D`.

- min_ions:

  Integer; minimum number of ions a group needs to count as a component.

- snr:

  Numeric; an ion apex must reach `snr` times that ion's noise (see
  [`.estimate_noise()`](https://pbulsink.github.io/moosaic/reference/dot-estimate_noise.md)).

- tolerance:

  Numeric; maximum apex spread within a group, in scans.

- min_shape:

  Numeric in 0 to 1; minimum correlation between an ion's profile and
  the model ion's profile around the apex. Ions shared with a
  neighbouring component fail this test and are left out of the group.

- smooth:

  Odd integer; Savitzky-Golay (quadratic) smoothing window in scans
  applied to each ion chromatogram before apex detection, so that
  scan-to-scan jitter does not scatter co-eluting apexes. Values below 3
  disable smoothing.

- call:

  Call environment for errors.

## Value

A tibble with one row per perceived component, ordered by apex: `apex`
(fractional scan index), `rt` (interpolated retention time), `n_ions`,
`model_ion` (the most intense ion in the group, as m/z) and `ions` (list
column of the grouped m/z values).

## Details

Apex positions are refined to a fraction of a scan by parabolic
interpolation. Groups are formed around the most intense unassigned apex
in turn, taking every unassigned apex within `tolerance` scans of it.
The shape test uses the model ion profile over +/- 3 scans of its apex.
