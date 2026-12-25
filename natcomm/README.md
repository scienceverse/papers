# Nature Communications corpus

A stratified sample of 1000 articles published in *Nature Communications*
between 2017 and 2026 (100 per year), assembled for validation of AI and
text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/natcomm.<id>.pdf` | Original PDF files (1000 files, split across two release assets: `natcomm_pdf_part1.zip`, `natcomm_pdf_part2.zip`) |
| `natcomm.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `natcomm_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (1,000 files, GitHub Release asset) |
| `natcomm_xml.zip` | The publisher's full-text XML (JATS), `natcomm.<id>.xml` (1,000 files, GitHub Release asset) |
| `natcomm_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `natcomm_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |

## Coverage

- **Journal**: Nature Communications (ISSN 2041-1723)
- **Publisher**: Springer Nature (Nature Publishing Group)
- **Years**: 2017-2026, exactly 100 articles per year (stratified random
  sample, not a complete corpus -- this journal publishes thousands of
  articles per year)
- **Papers**: 1000
- **License**: Mostly CC-BY 4.0; a minority of articles are CC-BY-NC-ND
  4.0 -- check each article's own license before reuse

## How papers were processed

1. DOIs retrieved from CrossRef using ISSN 2041-1723, 2017-2026
2. Non-research records (corrections, errata, addenda, meeting reports)
   excluded by title pattern
3. 100 articles randomly sampled per year (seed 20260620)
4. Open-access PDFs downloaded via Unpaywall API. When Unpaywall had no
   direct PDF link (common for very recently published articles not yet
   re-crawled), the publisher's PDF URL was reconstructed by resolving
   the DOI's redirect chain (`doi.org/{doi}` -> nature.com's real
   article slug)
5. PDFs converted to TEI-XML using GROBID 0.9
6. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **Resampling**: 18 articles initially sampled from 2026 were in-press
  (PDF not yet rendered on nature.com) and were replaced with fresh 2026
  draws. 7 articles failed GROBID conversion (6 PDFs too large for the
  conversion endpoint's upload limit, 1 transient HTTP failure) and were
  replaced with fresh same-year draws. 1 further article turned out to be
  an "Addendum: ..." notice (a correction-style record not caught by the
  title-pattern filter) and was replaced with one more same-year draw.
  Each replacement preserves the exact 100/year stratification.
- **DOIs**: GROBID's header-extracted DOI was unreliable for 1 article
  (a "Matters Arising" commentary, where GROBID picked up a garbled
  DOI string). Its `doi` value in `natcomm.rds` and `manifest.csv` has
  been overwritten with the verified DOI from the original CrossRef
  sample.
- 22 articles have real, substantial body text but GROBID failed to
  extract a title from the PDF; for these, the title was backfilled
  directly from CrossRef's bibliographic record for that DOI rather than
  excluding otherwise-good papers.

## Publisher XML

Added 2026-12-03. `natcomm_xml.zip` holds the publisher's full-text XML (JATS) of 1,000 of the 1,000 papers in `natcomm.rds`, named like the PDFs (`natcomm.<id>.xml`). All come from PubMed Central (the XML that Springer Nature deposited there, obtained through NCBI's E-utilities). Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

Every paper has XML.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `natcomm_xml.rds`: all 1,000 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `natcomm.rds`. Reading `natcomm_xml.rds` needs metacheck 0.5.1 or later.

```
Rscript build_xml.R natcomm --out <folder>
Rscript read_xml.R --manifest <folder>/natcomm/read_manifest.csv --xml <folder>/natcomm/jats --out <folder>/natcomm --name natcomm_xml
```

## Converted again on 2026-12-23

Release `natcomm-2026-12-25` replaces `natcomm-2026-06-20`. All 1,000 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `natcomm.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `natcomm_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 3 papers. The title is that of `manifest.csv` in 19 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `natcomm.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `natcomm.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 357 t- and F-tests (was 354), `all_p_values` 11,175 p-values (was 10,148), and `stat_effect_size` looks at 596 tests (was 581). Of these p-values, 33 stand in the notes below tables (was 0), which metacheck now reads from GROBID's files. At least 11 of these 33 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 11,142 p-values (was 10,148). 40 p-values of the previous `natcomm.rds`, in 10 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 33 in tables or legends, 7 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `natcomm_xml.rds` (1,000 papers). `papers_load("natcomm")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("natcomm", version = "grobid")` loads `natcomm.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name natcomm
Rscript finalize_rds.R <folder>/natcomm.rds <previous natcomm.rds> natcomm/manifest.csv <new natcomm.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('natcomm')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('natcomm_xml')  # read from the publisher's XML
```
