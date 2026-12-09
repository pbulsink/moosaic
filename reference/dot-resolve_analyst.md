# Resolve the analyst name, defaulting to the system user

Resolve the analyst name, defaulting to the system user

## Usage

``` r
.resolve_analyst(analyst)
```

## Arguments

- analyst:

  Character vector of analysts, or `NULL`.

## Value

A single string: the analysts joined with `"/"`, or the current system
user name when `analyst` is missing, empty, or all `""`.
