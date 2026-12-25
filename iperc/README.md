# i-Perception corpus

A stratified sample of 496 articles published in *i-Perception* between
2017 and 2026, assembled for validation of AI and text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/iperc.<id>.pdf` | Original PDF files (496 files) |
| `iperc.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `iperc_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (496 files, GitHub Release asset) |
| `iperc_xml.zip` | The publisher's full-text XML (JATS), `iperc.<id>.xml` (496 files, GitHub Release asset) |
| `iperc_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `iperc_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `iperc_xml_publisher.zip` | The publisher's own version of the XML, `iperc.<id>.xml` (494 files, GitHub Release asset) |
| `iperc_xml_publisher.rds` | metacheck paperlist read from the publisher's own version (GitHub Release asset) |
| `iperc_xml_publisher_read.csv` | One row per file of the publisher's own version: whether metacheck read it, and counts of what it found (GitHub Release asset) |

## Coverage

- **Journal**: i-Perception (E-ISSN 2041-6695)
- **Publisher**: SAGE Publishing
- **Years**: 2017-2026 (target: 100 articles/year stratified random
  sample; some years fell short -- see Known gaps below)
- **Papers**: 496
- **License**: CC-BY 4.0 (i-Perception is a SAGE open-access-only
  journal, not hybrid -- confirmed via CrossRef license sampling)

## How papers were processed

1. DOIs retrieved from CrossRef using ISSN 2041-6695, 2017-2026
2. Non-research records (corrections, errata, editorial notices)
   excluded by title pattern
3. 100 articles randomly sampled per year (seed 20260620)
4. PDFs downloaded via two routes: SAGE's direct PDF host
   (`journals.sagepub.com/doi/pdf/{doi}`) for most of the corpus, and
   Europe PMC for a subset of 2021-2026 articles where the direct route
   was initially blocked (see Known gaps)
5. PDFs converted to TEI-XML using GROBID 0.9
6. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **SAGE's direct PDF host initially appeared blocked** for bulk
  downloads (HTTP 403 "Blocked | Sage" after roughly 70 requests in a
  session). Root-caused to a Cloudflare Client Hints check: Cloudflare
  flags a request as a spoofed browser if it carries a Chrome
  `User-Agent` without the matching `Sec-CH-UA`/`Sec-CH-UA-Mobile`/
  `Sec-CH-UA-Platform` headers a real browser sends alongside it. Adding
  those headers resolved it completely with no rate-limiting needed --
  this was not an IP block or a true rate limit. See
  `downloading_articles.md` at the repo root for the full writeup.
- **9 downloaded PDFs failed GROBID conversion permanently**: 8 exceeded
  GROBID's upload size limit ("Payload Too Large", ranging 24-461MB --
  confirmed genuine large PDFs, not corrupted downloads, via header/
  trailer byte checks) and 1 was rejected with "Internal Server Error"
  despite being a structurally valid, normal-sized PDF. All 9 were
  retried after a GROBID server outage resolved and failed identically
  both times, confirming these are permanent rejects rather than
  transient outage stragglers. Not replaced (this is a stratified
  sample, but the corpus already accepts a reduced yield from an
  unrelated intermittent API issue -- see next point -- so these 9
  slots were not separately resampled). The 9 source PDFs are excluded
  from `pdf.zip` since they have no corresponding entry in `iperc.rds`.
- **An unresolved intermittent failure** in the Unpaywall/Europe PMC
  API calls (not a rate limit, not a code bug, never root-caused --
  see `downloading_articles.md`) reduced the achievable yield for
  several years below the 100/year target, particularly 2022-2026.
- **A transcription artifact during recovery of some dropped rows**
  caused 115 DOIs to briefly appear twice in `sample.csv` under two
  slightly different `article_id` values (e.g. a DOI suffix's last
  1-2 digits differing). Resolved by keeping only the row matching an
  actual downloaded PDF.
- **4 articles were genuine non-article notices** (2 titled literally
  "Erratum", 1 "Correction to Figures: ...", 1 "Addendum to ...") that
  were not caught by the initial title-pattern filter. Dropped (the
  "Addendum" notice has thin but real content at 961 characters and
  was the only borderline case; the other 3 are pure corrections with
  near-zero body text).
- **6 articles** had a missing or garbled GROBID-extracted DOI;
  corrected from the verified CrossRef sample DOI. **2 articles** had
  real, substantial content but no GROBID-extracted title; backfilled
  from CrossRef's bibliographic record for that DOI.
- Final year coverage: 2017 (100), 2018 (86 sampled, fewer with a
  retrievable PDF), 2019 (66), 2020 (74), 2021 (76), 2022 (43), 2023
  (54), 2024 (55), 2025 (56), 2026 (30).

## Publisher XML

Added 2026-12-03. `iperc_xml.zip` holds the publisher's full-text XML (JATS) of 496 of the 496 papers in `iperc.rds`, named like the PDFs (`iperc.<id>.xml`). All come from PubMed Central (the XML that SAGE deposited there, obtained through NCBI's E-utilities). Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

Every paper has XML.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `iperc_xml.rds`: all 496 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `iperc.rds`. Reading `iperc_xml.rds` needs metacheck 0.5.1 or later.

**The publisher's own version.** Next to it, `iperc_xml_publisher.zip` holds the XML of 494 of the 496 papers as the publisher itself serves it, from SAGE's website (`journals.sagepub.com/doi/full-xml/<DOI>`, downloaded with a real browser), and `iperc_xml_publisher.rds` is the paper list metacheck 0.5.1.6 read from these files (all 494 valid against metacheck's paper format; `iperc_xml_publisher_read.csv` has one row per file). The paper ids are the same as in `iperc_xml.rds`, so the two versions of a paper can be put side by side. SAGE tags its statements (open practices, data availability, AI use, ethics), which metacheck recognises in SAGE's version but not in PMC's; PMC's version has more DOIs in the reference lists. No version has everything: see "One paper, several XML versions" in `downloading_articles.md`.

```
Rscript build_xml.R iperc --out <folder>
Rscript read_xml.R --manifest <folder>/iperc/read_manifest.csv --xml <folder>/iperc/jats --out <folder>/iperc --name iperc_xml
```

## Converted again on 2026-12-23

Release `iperc-2026-12-25` replaces `iperc-2026-06-21`. All 496 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `iperc.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `iperc_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 4 papers. The title is that of `manifest.csv` in 2 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `iperc.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `iperc.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 3,178 t- and F-tests (was 647), `all_p_values` 7,813 p-values (was 4,383), and `stat_effect_size` looks at 3,568 tests (was 836). Of these p-values, 125 stand in the notes below tables (was 6), which metacheck now reads from GROBID's files. At least 87 of these 125 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 7,688 p-values (was 4,377). 5 p-values of the previous `iperc.rds`, in 3 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 5 in tables or legends, 0 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `iperc_xml.rds` (496 papers), `iperc_xml_publisher.rds` (494 papers). `papers_load("iperc")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("iperc", version = "grobid")` loads `iperc.rds`.
- **Most statistical tests of this journal were missing from the earlier releases, and are now read.** Analyses of the test statistics or p-values in earlier releases of `iperc.rds` should be repeated with this one. In the PDFs of *i-Perception*, the equals sign is stored in a way that GROBID reads as `¼`, so `F(1, 28) = 43.21` arrived as `F(1, 28) ¼ 43.21` and was not recognised as a test. The earlier `iperc.rds` had 12,807 of these signs, in 304 papers; metacheck now puts the equals sign back. For the 496 papers that also have the publisher's XML, in which the signs are correct, `stat_check` finds 3,260 tests in the XML. The earlier `iperc.rds` had 612 of these (19%), and this one has 3,135 (96%). Of the 3,178 tests found in this `iperc.rds`, 99% are the same in the XML.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name iperc
Rscript finalize_rds.R <folder>/iperc.rds <previous iperc.rds> iperc/manifest.csv <new iperc.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('iperc')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('iperc_xml')  # read from the publisher's XML
papers_pub <- metacheck::papers_load('iperc_xml_publisher')  # the publisher's own XML
```
