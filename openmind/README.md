# Open Mind corpus

A complete corpus of 293 articles published in *Open Mind* between
2017 and 2026, assembled for validation of AI and text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/openmind.<id>.pdf` | Original PDF files (293 files) |
| `openmind.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `openmind_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (293 files, GitHub Release asset) |
| `openmind_xml.zip` | The publisher's full-text XML (JATS), `openmind.<id>.xml` (267 files, GitHub Release asset) |
| `openmind_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `openmind_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `xml_missing.csv` | The papers without XML, and why |

## Coverage

- **Journal**: Open Mind (E-ISSN 2470-2986)
- **Publisher**: MIT Press
- **Years**: 2017-2026
- **Papers**: 293 (this is a **complete corpus** -- Open Mind has only
  295 total CrossRef-registered journal-article records; 1 was a
  genuine non-article notice (bare "Erratum" title) and 1 PDF exceeded
  GROBID's upload size limit, both excluded)
- **License**: CC-BY 4.0 (Open Mind is a fully open-access MIT Press
  journal; CrossRef's `license` field was empty for 36/295 records
  despite this, confirmed empirically via Unpaywall rather than
  trusting CrossRef's field for this journal)

## How papers were processed

1. All 295 DOIs retrieved from CrossRef using ISSN 2470-2986 (no
   sampling needed -- this is the entire journal)
2. Non-research records excluded by title pattern (0 caught at this
   stage; 1 bare-"Erratum"-titled notice slipped through and was caught
   in the post-conversion audit instead)
3. PDFs downloaded via Unpaywall's `best_oa_location` URL, falling back
   to Europe PMC where available
4. PDFs converted to TEI-XML using GROBID 0.9
5. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **MIT Press's PDF host (`direct.mit.edu`) is behind the same
  Cloudflare Client Hints check** documented for SAGE/i-Perception:
  requests with a Chrome User-Agent but no `Sec-CH-UA`/`Sec-CH-UA-
  Mobile`/`Sec-CH-UA-Platform` headers get flagged (`Cf-Mitigated:
  challenge`). Unlike SAGE, this check appeared to apply
  *probabilistically* even with the correct headers present (spot
  checks: 1 success in 5 identical requests) -- mitigated with a
  4-try retry-with-backoff wrapper around the download, which
  recovered the large majority of cases across two follow-up passes
  (63 -> 134 -> 279 -> 289 -> 294 PDFs across successive runs).
- **1 article's only resolvable PDF link was a DOI redirect**, not a
  direct PDF URL (Unpaywall's `best_oa_location.url` pointed at
  `doi.org/...` rather than a `direct.mit.edu` PDF link). Recovered by
  resolving the DOI redirect to the article landing page and scraping
  the `article-pdf/doi/...` link from the page HTML directly (same
  general technique as the eLife corpus's landing-page scrape).
- **1 PDF exceeded GROBID's upload size limit** ("Payload Too Large")
  and was excluded -- not replaced, since this is a complete corpus
  rather than a sample (no replacement candidate exists).
- **1 article was a genuine non-article notice**: a bare "Erratum"
  title (no colon, no trailing text -- the same edge case documented
  for i-Perception) that slipped through the title-pattern filter and
  was caught and dropped during the post-conversion quality audit.
- **3 articles** had a missing or garbled GROBID-extracted DOI;
  corrected from the verified CrossRef sample DOI.
- Final year coverage: 2017 (15), 2018 (4), 2019 (9), 2020 (8), 2021
  (14), 2022 (18), 2023 (45), 2024 (61), 2025 (89), 2026 (32) -- these
  reflect Open Mind's actual publication volume by year, not a
  sampling target (this is the complete journal).

## Publisher XML

Added 2026-12-03. `openmind_xml.zip` holds the publisher's full-text XML (JATS) of 267 of the 293 papers in `openmind.rds`, named like the PDFs (`openmind.<id>.xml`). All come from PubMed Central (the XML that MIT Press deposited there, obtained through NCBI's E-utilities). Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

26 papers have no XML (`xml_missing.csv`): they are not in PubMed Central, and the publisher gives no XML link.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `openmind_xml.rds`: all 267 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `openmind.rds`. Reading `openmind_xml.rds` needs metacheck 0.5.1 or later.

```
Rscript build_xml.R openmind --out <folder>
Rscript read_xml.R --manifest <folder>/openmind/read_manifest.csv --xml <folder>/openmind/jats --out <folder>/openmind --name openmind_xml
```

## Converted again on 2026-12-23

Release `openmind-2026-12-25` replaces `openmind-2026-06-21`. All 293 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `openmind.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `openmind_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 0 papers. The title is that of `manifest.csv` in 1 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `openmind.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `openmind.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 1,352 t- and F-tests (was 1,320), `all_p_values` 5,791 p-values (was 5,059), and `stat_effect_size` looks at 1,882 tests (was 1,855). Of these p-values, 51 stand in the notes below tables (was 2), which metacheck now reads from GROBID's files. At least 41 of these 51 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 5,740 p-values (was 5,057).
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `openmind_xml.rds` (267 papers). `papers_load("openmind")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("openmind", version = "grobid")` loads `openmind.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name openmind
Rscript finalize_rds.R <folder>/openmind.rds <previous openmind.rds> openmind/manifest.csv <new openmind.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('openmind')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('openmind_xml')  # read from the publisher's XML
```
