# Changelog

## moosaic 0.0.0.9000

- FID quantification now defaults to vertical-drop integration of the
  original unsmoothed FID between resolved peak boundaries and a zero
  baseline, without tangent or valley-connecting skims. Unresolved
  components share the full peak by fitted-profile proportions. Areas
  are assigned after all localized fits, independently of fitting cores.
  Set `fid_integration_method = "als_share"` with
  [`set_moosaic_options()`](https://pbulsink.github.io/moosaic/reference/set_moosaic_options.md)
  to retain legacy integration. Reprocess existing results to use the
  new areas.
- [`process_sample()`](https://pbulsink.github.io/moosaic/reference/process_sample.md)
  gains a `report_path` argument; when set, it writes the PDF and Excel
  reports to that path (each writer substitutes its own extension) once
  quantification and summarisation finish.
- New [`print()`](https://rdrr.io/r/base/print.html) methods for
  `gcms_fid_exp`, `moosaic_result` and `moosaic_sample`. Each stage
  function now stamps a `stage` attribute so a single adaptive
  [`print()`](https://rdrr.io/r/base/print.html) summarises the object
  at any point in the pipeline.
- [`process_sample()`](https://pbulsink.github.io/moosaic/reference/process_sample.md)
  verbose output now gives a clear FID baseline verdict (with numeric
  detail only when it fails) and an identification count/quality
  breakdown, replacing the placeholder messages.
- [`process_sample()`](https://pbulsink.github.io/moosaic/reference/process_sample.md)
  validates processing options and the spectral search library before
  reading input files.
- [`deconvolve_run()`](https://pbulsink.github.io/moosaic/reference/deconvolve_run.md)
  supports optional progress reporting and retains localized components
  by non-overlapping apex ownership.
- [`detect_fid_windows()`](https://pbulsink.github.io/moosaic/reference/detect_fid_windows.md)
  localizes crowded merged regions using new `window_max_width` (0.5
  min) and `window_max_peaks` (4) options. Both accept `Inf` to restore
  legacy merging. Fit intervals retain padding and at least two
  available MS scans.
- [`identify_components()`](https://pbulsink.github.io/moosaic/reference/identify_components.md)
  reports the searchable component count and displays a progress bar
  when `verbose = TRUE`, preserving the batched library search.
