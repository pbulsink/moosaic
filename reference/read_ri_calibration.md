# Read an RI calibration file

Read an RI calibration file

## Usage

``` r
read_ri_calibration(path)
```

## Arguments

- path:

  Path to a whitespace-delimited `.CAL` file with no header and one
  reference compound per line: `rt RI col3 col4 name` (the name may
  contain spaces), or to a `.csv` export with `Time`, `RI` and `Type`
  columns.

## Value

A tibble with `rt`, `ri` (numeric) and `name`; `.CAL` files also carry
the numeric `col3` and `col4` columns.

## Details

The format is chosen by file extension: `.csv` files are parsed by the
CSV reader, anything else as a ChemStation `.CAL` file. Blank lines are
ignored in the `.CAL` format. Aborts if the file is missing, a field is
not numeric, or there are fewer than two references. The `.CAL` format
additionally requires `rt` and `ri` to be strictly increasing; the CSV
format may mix an alkane ladder with named targets and is sorted by
retention time.
