# Merge same-name duplicate components

After identification, neighbouring analyte components that received the
same compound name and whose apexes are within `max_gap` minutes of each
other are treated as one compound split by the deconvolution.

## Usage

``` r
.merge_duplicate_components(result, max_gap)
```

## Arguments

- result:

  An identified `moosaic_result` (see
  [`identify_components()`](https://pbulsink.github.io/moosaic/reference/identify_components.md)).

- max_gap:

  Numeric; maximum retention-time gap (min) between consecutive
  same-name apexes for them to merge. `0` disables merging.

## Value

`result` with merged `components`. Each merged component keeps the
identity, spectrum, retention time and hits of its best-scoring member
(highest top `final` score, ties broken by FID area), with `area_fid`
and `area_ms` summed, `fid_ms_ratio` recomputed, and `merged_ids`
listing the member ids (kept member first). Component order is otherwise
kept.

## Details

Background and unnamed components never merge. Runs chain: each apex
need only lie within `max_gap` of the previous one with the same name,
so window boundaries do not prevent merging.
