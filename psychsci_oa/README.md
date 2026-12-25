# Psychological Science open-access subset corpus

A corpus of 270 articles published in *Psychological Science*, filtered
down from a larger locally-held collection to only those independently
confirmed to carry an open Creative Commons license (CC-BY or CC-BY-NC),
assembled for validation of AI and text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, license URL, filenames, provenance; `jats_file` names the paper's SAGE XML file |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script (license-check + filter step) |
| `build_xml.R` | Adds SAGE's full-text XML of each paper (see below) |
| `pdf/psychsci_oa.<id>.pdf` | Original PDF files (270 files) |
| `psychsci_oa.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `psychsci_oa_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (270 files, GitHub Release asset) |
| `psychsci_oa_xml.zip` | SAGE's full-text XML (JATS), `psychsci_oa.<id>.xml` (270 files, GitHub Release asset) |
| `psychsci_oa_xml.rds` | metacheck paperlist read from SAGE's XML (GitHub Release asset) |
| `psychsci_oa_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `psychsci_oa_xml_publisher.zip`, `psychsci_oa_xml_publisher.rds`, `psychsci_oa_xml_publisher_read.csv` | The same 270 SAGE files and their paper list, under the name the other corpora use for the publisher's own version (GitHub Release assets) |

## Coverage

- **Journal**: Psychological Science (ISSN 0956-7976, electronic ISSN 1467-9280)
- **Publisher**: SAGE Publications, for the Association for Psychological Science
- **Years**: 2014-2026 (uneven distribution -- see Known gaps below)
- **Papers**: 270, filtered from a locally-held collection of 1,903 PDFs
- **License**: CC-BY 4.0 or CC-BY-NC 4.0/3.0, per article -- check
  `manifest.csv`'s `license_url` column for the specific license of any
  given paper

## How this corpus was built

Unlike the other corpora in this repository, this one did not start with
a fresh CrossRef sample -- it started from a much larger, **already
downloaded** local collection of 1,903 *Psychological Science* PDFs
(SAGE DOI prefix `10.1177/`). Most articles in that journal are **not**
open access (SAGE journals typically only grant a text-and-data-mining
license, not a redistributable Creative Commons license), so before
building this corpus, every one of the 1,903 PDFs was checked against
CrossRef's `license` field for its DOI:

1. For each PDF, the DOI (`10.1177/{filename}`) was queried against
   CrossRef's `/works/{doi}` endpoint.
2. An article was classified **open** only if at least one of its
   license URLs pointed to `creativecommons.org/licenses/*` or
   `creativecommons.org/publicdomain/*`. SAGE's universal
   text-and-data-mining license (`journals.sagepub.com/page/policies/
   text-and-data-mining-license`) does **not** count as open on its own
   -- it permits computational analysis under a publisher agreement, not
   redistribution.
3. Of 1,903 PDFs checked, only **271** had a genuine CC license; 1,592
   did not (closed or TDM-only), and 40 had no CrossRef record to check.
4. Those 271 PDFs were copied into this corpus's `pdf/` folder and
   converted with GROBID; the publication year for each was looked up
   from CrossRef separately (not derivable from the DOI suffix).

See `build.R` for the complete reproducible pipeline, including the
license-classification logic.

### Publisher XML (added 2026-12-03)

SAGE's full-text XML (JATS) of every paper was downloaded from
`journals.sagepub.com/doi/full-xml/<DOI>` for a larger Psychological
Science corpus, which holds all 270 papers of this one. `build_xml.R`
takes this corpus's papers from that download and checks that each file
gives the paper's own DOI and has a body (all 270 do). The files were read
with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this
repository), which made `psychsci_oa_xml.rds`:

```
Rscript psychsci_oa/build_xml.R --zip <path to psychsci_xml.zip> --out <folder>
Rscript read_xml.R --manifest <folder>/read_manifest.csv --xml <folder>/jats --out <folder> --name psychsci_oa_xml
```

All 270 papers were read, all are valid against metacheck's paper format,
and all have their own DOI. The paper ids are the same as in
`psychsci_oa.rds`. The XML keeps the structure of tables and the reference
list as SAGE published them, which the conversion of the PDF can lose.
Reading `psychsci_oa_xml.rds` needs metacheck 0.5.1 or later.

The release also holds `psychsci_oa_xml_publisher.zip`, `.rds` and `_read.csv`. In other corpora these hold the publisher's own version next to PubMed Central's; here `psychsci_oa_xml.zip` is already SAGE's own version, and the files of `psychsci_oa_xml_publisher.zip` are the same 270 files, byte for byte (checked 2026-12-04).

## Known gaps and data-quality notes

- **Year distribution is uneven and skewed recent**: this corpus is *not*
  a stratified sample -- it is every open-access article that happened to
  be in the original 1,903-PDF local collection. Coverage by year:
  2014 (2), 2017 (7), 2018 (5), 2019 (9), 2020 (21), 2021 (51), 2022 (46),
  2023 (53), 2024 (32), 2025 (35), 2026 (1). There are no articles at all
  from 2015 or 2016 in this corpus -- this reflects gaps in the original
  local collection and/or in which articles SAGE made open access in
  those years, not a deliberate exclusion.
- **DOIs**: GROBID's header-extracted DOI was unreliable for 7 articles.
  All `doi` values in `psychsci_oa.rds` and `manifest.csv` have been
  overwritten with the verified DOI used to query CrossRef in the first
  place.
- 1 article was excluded after a full-corpus audit (an "Erratum to ..."
  notice with no real body content). 2 articles had real, substantial
  content but GROBID failed to extract a title from the PDF; for these
  two only, the title was backfilled directly from CrossRef's
  bibliographic record for that DOI (the same source used to confirm the
  license in the first place) rather than excluding otherwise-good
  papers.
- This corpus does **not** represent "all open-access Psychological
  Science articles" -- it represents the open-access subset of one
  particular local PDF collection. A genuinely complete open-access
  corpus for this journal would need a fresh CrossRef-wide scan rather
  than starting from a pre-existing download.

## Converted again on 2026-12-23

Release `psychsci_oa-2026-12-25` replaces `psychsci_oa-2026-06-20`. All 270 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `psychsci_oa.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `psychsci_oa_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 7 papers. The title is that of `manifest.csv` in 7 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `psychsci_oa.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `psychsci_oa.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 2,351 t- and F-tests (was 2,298), `all_p_values` 7,411 p-values (was 5,725), and `stat_effect_size` looks at 2,627 tests (was 2,551). Of these p-values, 153 stand in the notes below tables (was 10), which metacheck now reads from GROBID's files. At least 136 of these 153 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 7,258 p-values (was 5,715). 6 p-values of the previous `psychsci_oa.rds`, in 3 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 5 in tables or legends, 1 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `psychsci_oa_xml.rds` (270 papers), `psychsci_oa_xml_publisher.rds` (270 papers). `papers_load("psychsci_oa")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("psychsci_oa", version = "grobid")` loads `psychsci_oa.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name psychsci_oa
Rscript finalize_rds.R <folder>/psychsci_oa.rds <previous psychsci_oa.rds> psychsci_oa/manifest.csv <new psychsci_oa.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('psychsci_oa')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('psychsci_oa_xml')  # read from SAGE's XML
# 'psychsci_oa_xml_publisher' holds the same files as 'psychsci_oa_xml'
```