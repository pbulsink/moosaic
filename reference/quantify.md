# Quantify identified components (Polyarc)

Converts raw FID component areas to amounts using the Polyarc response
model \$\$m_i = m_t \frac{F_i}{F_t} \frac{C_t}{C_i} \frac{M_i}{M_t}\$\$
where `F` is the FID area, `C` the carbon count and `M` the molar mass.

## Usage

``` r
quantify(result, info, style = NULL, reference_peak = NULL, cal_table = NULL)
```

## Arguments

- result:

  A `moosaic_result` after
  [`identify_components()`](https://pbulsink.github.io/moosaic/reference/identify_components.md).

- info:

  Sample metadata from
  [`sample_info()`](https://pbulsink.github.io/moosaic/reference/sample_info.md).

- style:

  `"internal"` (single-peak-pick total-carbon quantification relative to
  a reference peak), or an external calibration curve: `"slope"`,
  `"slope_intercept"` or `"quadratic"`. `NULL` (default) uses
  `"slope_intercept"` when a calibration table is available (see
  `cal_table`) and `moosaic.quant_style` (`"internal"` by default)
  otherwise.

- reference_peak:

  Component id of the reference peak for `style = "internal"`; `NULL`
  picks the largest well-identified peak. Ignored for external styles.

- cal_table:

  Calibration table from
  [`read_calibration_table()`](https://pbulsink.github.io/moosaic/reference/read_calibration_table.md);
  `NULL` uses option `moosaic.calibration_table` (set with
  [`specify_calibration_table()`](https://pbulsink.github.io/moosaic/reference/specify_calibration_table.md)).
  Used for external styles; an explicit `style = "internal"` ignores it.
  Without a table, external styles fall back to the built-in calibration
  data.

## Value

`result` with a `peaks` tibble (one row per analyte component by
retention time: the peak table columns plus `origin`, `family`,
`solvent`, `amount_ug_ml`, `wt_pct`, `quant_basis` and
`calibration_target`) and a `quant` list (`style`, `reference_peak`,
`info`).

## Details

Only the unsmoothed FID component areas are used. By default,
[`deconvolve_run()`](https://pbulsink.github.io/moosaic/reference/deconvolve_run.md)
and
[`process_window()`](https://pbulsink.github.io/moosaic/reference/process_window.md)
use vertical-drop integration on the original FID sampling grid:
resolved peak boundaries drop to zero, with no line connecting the
valleys and no tangent skim. Components within an unresolved peak share
its complete area by fitted-profile proportions. Fitting-window cores do
not truncate these areas. The input FID should have a zero baseline; any
instrument offset or drift must be corrected separately, not by joining
peak valleys. Set `moosaic.fid_integration_method = "als_share"` before
deconvolution to retain the previous core-only scan-share areas. Peaks
without an identification receive an estimated formula by interpolation
along the run (see
[`.interpolate_unknowns()`](https://pbulsink.github.io/moosaic/reference/dot-interpolate_unknowns.md)),
so every peak is quantified. With `"internal"`, amounts are normalised
to total `1e6 * density` ug/mL (100 wt%); the reference peak is marked
`"Target"`. With an external curve, calibration targets found in the
sample (matched by name) are read off their curve, scaled by the
dilution, and all other peaks are scaled from the nearest preceding
target of the same type (hydrocarbon or oxygenate). Calibration points
with a zero response are treated as below detection. Quantification uses
the stored component areas; changing the integration method requires
rerunning deconvolution.

## Examples

``` r
if (FALSE) { # \dontrun{
res <- identify_components(deconvolve_run(exp))
quantify(res, sample_info("S1", density = 0.85))$peaks
} # }
```
