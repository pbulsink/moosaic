# Challenge register

## 2026-11-27: trace oxygenates vs AMDIS (phenols-in-diesel)

Per-window diagnostics (`dev/diagnose_targets.R`) showed phenol, 2-methyl-,
2-methoxy- and 2-ethylphenol were already resolved and identified as top hits
(MF 770-904) in their windows. 1-octanol (AMDIS 19.4954 min, model ion 56,
purity 0.4) has no FID apex or shoulder, so FID-seeded ALS never gave it a
column; raising `rank_max`/`svd_var_threshold` did not help.

Added AMDIS-style MS perception behind `moosaic.peak_detection_signals =
"both"`: `.ms_component_perception()` (smoothed per-ion apexes grouped around
the strongest apex, shape-checked), `.add_ms_seeds()` (extra ALS columns for
unexplained groups) and `.model_peak_spectrum()` (spectrum from the model-ion
shape, since ALS blended the trace seed with the neighbouring cyclohexane).
With it, 1-octanol is the top hit at 19.492 min (MF 706) and the four phenols
are still found. Shape correlation 0.9 was too strict on real data (octanol
ions dropped); default is 0.7. Real windows are also forced to 6 segments
("splitting the widest segment"), producing same-name duplicates ~0.03 min
apart; not addressed here. Full integration run with "both" still pending.

Follow-up: FID-seeded rank is now capped at resolvable FID peaks (+1 for a
shoulder, + `moosaic.window_split_extra`, default 0), and
`.merge_duplicate_components()` (run at the end of `identify_components()`)
merges same-name components within `moosaic.duplicate_merge_gap` (0.05 min),
keeping the best-scoring member and summing areas. On the five target windows
the component count fell 33 -> 30 and each target appears once (2-ethylphenol
merged from two). Full integration run still pending.

## 2026-11-19: crowded-run windowing

The live example had 1,819 FID detections merged into 63 windows, including
regions with hundreds of detections, while each fit allowed six analytes.
Localized cores (0.5 min, four apexes) produce 490 windows on that experiment.
One contextual interval initially contained a single scan; localized intervals
now expand to two available scans without changing ownership boundaries.

A noiseless 12-component crowded-chain regression recovers all 12 apexes and
their two-ion spectral ratios using the standard 99% SVD rank threshold.
At a deliberately stringent 99.999% threshold, neighboring tails inflate local
rank and can produce an extra split component and ALS non-convergence. Rank
selection and shifted duplicates remain separate challenges; core ownership is
not a spectral deduplication algorithm. The full example has not been refitted.

The fast suite also reports three existing noisy-shoulder sensitivity failures
in `test-detect_peaks.R` and two `process_sample()` errors from trailing empty
arguments in pre-existing progress-message changes. Those paths were not
modified by the localization work.
