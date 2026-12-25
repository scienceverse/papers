# Social Cognitive and Affective Neuroscience (SCAN) corpus

A stratified sample of 803 articles published in *Social Cognitive and
Affective Neuroscience* between 2017 and 2026, assembled for validation
of AI and text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, license, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/scan.<id>.pdf` | Original PDF files (803 files, split across release assets) |
| `scan.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `scan_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (803 files, GitHub Release asset) |
| `scan_xml.zip` | The publisher's full-text XML (JATS), `scan.<id>.xml` (791 files, GitHub Release asset) |
| `scan_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `scan_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `xml_missing.csv` | The papers without XML, and why |

## Coverage

- **Journal**: Social Cognitive and Affective Neuroscience (ISSN 1749-5016)
- **Publisher**: Oxford University Press (OUP)
- **Years**: 2017-2026 (target: 100 articles/year stratified random
  sample; some years fell short because of two later exclusion rounds
  -- see Known gaps below)
- **Papers**: 803
- **License**: Mixed CC-BY 4.0, CC-BY-NC 4.0, CC-BY-NC-ND 4.0, and a
  minority of public-domain or unspecified-but-confirmed-OA records --
  check each article's own license in `manifest.csv` before reuse

## How papers were processed

SCAN is a **hybrid** journal (not every article is open access), unlike
most other corpora in this repository. Each sampled article's OA status
was verified individually via Unpaywall before download, rather than
assumed from the journal's overall policy.

1. DOIs retrieved from CrossRef using ISSN 1749-5016, 2017-2026
2. Non-research records (corrections, errata, corrigenda, editorial
   notices) excluded by title pattern
3. 100 articles randomly sampled per year (seed 20260620)
4. OA status confirmed per article via the Unpaywall API
5. OUP's direct PDF host (`academic.oup.com`) is protected by a
   Cloudflare JS challenge that blocks automated downloads even for
   genuinely open-access articles, so PDFs were instead retrieved via
   each article's Europe PMC deposit (`europepmc.org/articles/{PMCID}
   ?pdf=render`), resolved from the DOI via Europe PMC's REST search API
6. PDFs converted to TEI-XML using GROBID 0.9
7. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **Oversized PDFs**: 50 articles' PDFs exceeded GROBID's upload size
  limit ("Payload Too Large"). Resampling found Europe PMC deposits for
  only 14 of the 50 needed replacements -- deposit coverage for this
  journal is sparse in several years, so this gap could not be fully
  closed. The 36 unreplaced slots reduce some years below the 100/year
  target (see the year breakdown in `manifest.csv`).
- **Non-article notices**: a full-corpus audit found 9 articles that
  were actually correction/erratum/editorial notices not caught by the
  initial title-pattern filter (8 "Corrigendum to: ..." / "Publisher's
  Note: ..." notices with genuinely thin content, plus one 2-page
  editorial note). These were dropped; resampling found Europe PMC
  replacements for 8 of the 9.
- **DOIs**: GROBID's header-extracted DOI was unreliable for 109
  articles (missing, truncated, or a citation's DOI picked up from the
  references section instead of the article's own). All affected `doi`
  values in `scan.rds` and `manifest.csv` have been overwritten with the
  verified DOI from the original CrossRef sample.
- 4 articles have real, substantial body text but GROBID failed to
  extract a title from the PDF; for these, the title was backfilled
  directly from CrossRef's bibliographic record for that DOI rather than
  excluding otherwise-good papers.
- Final year coverage: 2017 (100), 2018 (100), 2019 (71), 2020 (100),
  2021 (100), 2022 (61), 2023 (75), 2024 (78), 2025 (100), 2026 (46).

## Publisher XML

Added 2026-12-03. `scan_xml.zip` holds the publisher's full-text XML (JATS) of 791 of the 803 papers in `scan.rds`, named like the PDFs (`scan.<id>.xml`). All come from PubMed Central (the XML that Oxford University Press deposited there, obtained through NCBI's E-utilities). Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

12 papers have no XML (`xml_missing.csv`): PubMed Central holds only their front matter, without body text.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `scan_xml.rds`: all 791 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `scan.rds`. Reading `scan_xml.rds` needs metacheck 0.5.1 or later.

```
Rscript build_xml.R scan --out <folder>
Rscript read_xml.R --manifest <folder>/scan/read_manifest.csv --xml <folder>/scan/jats --out <folder>/scan --name scan_xml
```

## Converted again on 2026-12-23

Release `scan-2026-12-25` replaces `scan-2026-06-21`. All 803 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `scan.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `scan_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 109 papers. The title is that of `manifest.csv` in 7 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `scan.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `scan.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 306 t- and F-tests (was 243), `all_p_values` 23,956 p-values (was 16,705), and `stat_effect_size` looks at 6,825 tests (was 5,382). Of these p-values, 597 stand in the notes below tables (was 79), which metacheck now reads from GROBID's files. At least 256 of these 597 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 23,359 p-values (was 16,626). 14 p-values of the previous `scan.rds`, in 8 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 9 in tables or legends, 5 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `scan_xml.rds` (791 papers). `papers_load("scan")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("scan", version = "grobid")` loads `scan.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name scan
Rscript finalize_rds.R <folder>/scan.rds <previous scan.rds> scan/manifest.csv <new scan.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('scan')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('scan_xml')  # read from the publisher's XML
```
