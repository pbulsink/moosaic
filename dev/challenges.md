# Future work

## Real-data validation

- Re-run the full MS acquisition comparison for the 35–300 m/z runs (b/c/e) and confirm no-signal windows are retained without disrupting downstream results.
- Run the full phenols integration with `moosaic.peak_detection_signals = "both"`; verify recovery of 1-octanol and the four phenols, and confirm duplicate merging across the complete run.
- Refit the crowded real example using localized deconvolution. Check component recovery, shifted duplicates, and ALS convergence; investigate rank inflation and over-splitting at stringent SVD thresholds if they affect practical results.
- Validate that FID uses baseline-dropped integration method, instead of valley-to-valley. The Polyarc works best in quantification by baseline dropping. 
