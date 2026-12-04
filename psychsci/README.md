# Psychological Science open-access subset corpus

A corpus of 1937 articles published in *Psychological Science* between January 2014 and July 2026. 

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, conversion date, filenames|
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Largely reproducible build script |
| `pdf/psychsci.<id>.pdf` | Original PDF files (1937 files) |
| `psychsci.rds` | Compiled metacheck paperlist (GitHub Release asset) |

## Coverage

- **Journal**: Psychological Science (ISSN 0956-7976, electronic ISSN 1467-9280)
- **Publisher**: SAGE Publications, for the Association for Psychological Science
- **Years**: 2014-2026
- **Papers**: 1937
- **License**: mostly copyrights, some CC-BY

## How this corpus was built

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

## Loading in R

```r
metacheck::papers_load('psychsci')
papers <- metacheck::papers_load('psychsci')
```