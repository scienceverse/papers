# Collabra: Psychology corpus

A complete corpus of all 749 open-access articles published in
*Collabra: Psychology* from 2017 to June 2026, assembled for validation of
AI and text-mining tools.

## Contents

| File | Description |
|------|-------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/collabra.<id>.pdf` | Original PDF files (749 files, ~915 MB total) |
| `collabra.rds` | Compiled metacheck paperlist (GitHub Release asset) |
| `collabra_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (749 files, GitHub Release asset) |

## Coverage

- **Journal**: Collabra: Psychology (ISSN 2474-7394)
- **Publisher**: University of California Press
- **Years**: 2017-2026
- **Papers**: 749 (complete as of 2026-06-16)
- **License**: CC-BY 4.0

## How papers were processed

1. DOIs retrieved from CrossRef using ISSN 2474-7394
2. Open-access PDFs downloaded via Unpaywall API
3. PDFs converted to TEI-XML using GROBID 0.9
4. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps

- `10.1525/collabra.161957`: required manual re-download from PsyArXiv
  due to corrupted PDF from UC Press
- `10.1525/collabra.35903`: required manual download
- **No publisher XML** (checked 2026-12-03): UC Press's article pages link
  no XML, and PubMed Central holds 23 of the 749 papers, all of them author
  manuscripts (NIHMS), not the published version. So, unlike the other
  corpora, Collabra has no `collabra_xml` paperlist.

## Converted again on 2026-12-23

Release `collabra-2026-12-25` replaces `collabra-2026-06-19`. All 749 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `collabra.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `collabra_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 0 papers. The title is that of `manifest.csv` in 3 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `collabra.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `collabra.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 5,051 t- and F-tests (was 4,778), `all_p_values` 16,421 p-values (was 13,855), and `stat_effect_size` looks at 5,949 tests (was 5,664). Of these p-values, 385 stand in the notes below tables (was 59), which metacheck now reads from GROBID's files. At least 271 of these 385 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 16,036 p-values (was 13,796).

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name collabra
Rscript finalize_rds.R <folder>/collabra.rds <previous collabra.rds> collabra/manifest.csv <new collabra.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('collabra')
```
