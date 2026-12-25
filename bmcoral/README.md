# BMC Oral Health corpus

A stratified random sample of 1,000 open-access articles published in
*BMC Oral Health* from 2016 to 2025, assembled for validation of AI and
text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/bmcoral.<id>.pdf` | Original PDF files (1,000 files) |
| `bmcoral.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `bmcoral_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (1,000 files, GitHub Release asset) |
| `bmcoral_xml.zip` | The publisher's full-text XML (JATS), `bmcoral.<id>.xml` (1,000 files, GitHub Release asset) |
| `bmcoral_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `bmcoral_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |

## Coverage

- **Journal**: BMC Oral Health (ISSN 1472-6831)
- **Publisher**: BioMed Central / Springer Nature
- **Years**: 2016-2025
- **Papers**: 1,000 (stratified random sample, 100 per year)
- **License**: Mostly CC-BY 4.0; a minority of articles are
  CC-BY-NC-ND 4.0 -- check each article's own license before reuse

## How papers were processed

1. DOIs retrieved from CrossRef using ISSN 1472-6831, 2016-2025
2. Non-research records (corrections, errata, retractions, replies to
   letters, meeting reports) excluded by title pattern
3. Stratified random sample of 100 articles per year (seed: 20260619)
4. Open-access PDFs downloaded via Unpaywall API, falling back to the
   Springer `link.springer.com/content/pdf` direct-download URL pattern
5. PDFs converted to TEI-XML using GROBID 0.9
6. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **DOIs**: every paper's `doi` value in `bmcoral.rds` and
  `manifest.csv` was overwritten with the verified DOI from the original
  CrossRef sample (rather than trusting GROBID's raw header extraction),
  consistent with the approach used for the other corpora in this
  repository.
- 21 articles from the initial random sample were excluded after the fact
  (1 PDF exceeded GROBID's upload size limit; 20 had a GROBID parsing gap
  that left `titleStmt/title` empty despite substantial extracted body
  text) and replaced with fresh draws from the same per-year CrossRef
  pool, preserving the 100/year stratification.

## Publisher XML

Added 2026-12-03. `bmcoral_xml.zip` holds the publisher's full-text XML (JATS) of 1,000 of the 1,000 papers in `bmcoral.rds`, named like the PDFs (`bmcoral.<id>.xml`). All come from PubMed Central (the XML that BMC deposited there, obtained through NCBI's E-utilities). Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

Every paper has XML.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `bmcoral_xml.rds`: all 1,000 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `bmcoral.rds`. Reading `bmcoral_xml.rds` needs metacheck 0.5.1 or later.

```
Rscript build_xml.R bmcoral --out <folder>
Rscript read_xml.R --manifest <folder>/bmcoral/read_manifest.csv --xml <folder>/bmcoral/jats --out <folder>/bmcoral --name bmcoral_xml
```

## Converted again on 2026-12-23

Release `bmcoral-2026-12-25` replaces `bmcoral-2026-06-19`. All 1,000 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `bmcoral.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `bmcoral_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 0 papers. The title is that of `manifest.csv` in 2 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `bmcoral.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `bmcoral.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 31 t- and F-tests (was 29), `all_p_values` 17,831 p-values (was 9,265), and `stat_effect_size` looks at 52 tests (was 50). Of these p-values, 584 stand in the notes below tables (was 118), which metacheck now reads from GROBID's files. At least 166 of these 584 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 17,247 p-values (was 9,147). 58 p-values of the previous `bmcoral.rds`, in 14 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 50 in tables or legends, 8 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `bmcoral_xml.rds` (1,000 papers). `papers_load("bmcoral")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("bmcoral", version = "grobid")` loads `bmcoral.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name bmcoral
Rscript finalize_rds.R <folder>/bmcoral.rds <previous bmcoral.rds> bmcoral/manifest.csv <new bmcoral.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('bmcoral')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('bmcoral_xml')  # read from the publisher's XML
```
