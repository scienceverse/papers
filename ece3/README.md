# Ecology and Evolution corpus

A stratified sample of 1,543 articles published in *Ecology and
Evolution* between 2011 and 2026, assembled for validation of AI and
text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, license, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/ece3.<id>.pdf` | Original PDF files (1,543 files, split across release assets) |
| `ece3.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `ece3_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (1,543 files, GitHub Release asset) |
| `ece3_xml.zip` | The publisher's full-text XML (JATS), `ece3.<id>.xml` (1,536 files, GitHub Release asset) |
| `ece3_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `ece3_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `ece3_xml_publisher.zip` | The publisher's own version of the XML, `ece3.<id>.xml` (1,509 files, GitHub Release asset) |
| `ece3_xml_publisher.rds` | metacheck paperlist read from the publisher's own version (GitHub Release asset) |
| `ece3_xml_publisher_read.csv` | One row per file of the publisher's own version: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `xml_missing.csv` | The papers without XML, and why |

## Coverage

- **Journal**: Ecology and Evolution (ISSN 2045-7758)
- **Publisher**: Wiley (John Wiley & Sons)
- **Years**: 2011-2026 (target: 100 articles/year stratified random
  sample; 2011 only had 79 total articles in CrossRef for that year, and
  several other years fell slightly short of 100 because of download
  failures and one excluded non-article notice -- see Known gaps below)
- **Papers**: 1,543
- **License**: Mixed. Ecology and Evolution is a fully open-access
  journal, but the specific CC license varies by article: a random
  sample of 60 manifest entries found 49 CC-BY 4.0, 6 CC-BY 3.0, 4
  CC-BY-NC 3.0, and 1 article with only a generic Wiley
  terms-and-conditions link (no explicit CC license recorded in
  CrossRef). Check each article's own license before reuse -- do not
  assume CC-BY for the whole corpus.

## How papers were processed

Every *Ecology and Evolution* article is open access, but Wiley's own
PDF host (`onlinelibrary.wiley.com`) is effectively blocked for
automated downloads by active, adaptive Cloudflare bot protection (see
`downloading_articles.md`'s "Publisher access: a spectrum" section).
Every sampled DOI tested ahead of the full build had a Europe PMC
deposit with a downloadable PDF, so this corpus was downloaded entirely
via Europe PMC instead of attempting the Wiley host.

1. DOIs retrieved from CrossRef using ISSN 2045-7758, 2011-2026
2. Non-research records (corrections, errata, corrigenda, editorial
   notices) excluded by title pattern
3. 100 articles randomly sampled per year (seed 20260621)
4. OA status confirmed per article via the Unpaywall API (all 1,579
   sampled articles returned `is_oa: TRUE`, as expected for a fully-OA
   journal)
5. PDFs retrieved via each article's Europe PMC deposit
   (`europepmc.org/articles/{PMCID}?pdf=render`), resolved from the DOI
   via Europe PMC's REST search API
6. PDFs converted to TEI-XML using GROBID 0.9
7. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **Intermittent download failures**: the initial download pass
  recovered 1,314/1,579 sampled articles (83%). Spot-checking several
  "failed" DOIs showed their Europe PMC PDFs downloaded successfully
  when retried in isolation seconds later -- the documented
  intermittent-failure pattern for long-running API call sequences, not
  a real coverage gap. Two full reruns of the (idempotent) download
  script recovered nearly all of the rest: 1,528, then 1,554/1,579
  (98.4%) after the second pass. The remaining 25 articles had no
  resolvable Europe PMC deposit and were accepted as a genuine, small
  gap rather than retried further.
- **Oversized PDFs**: 11 of the 1,554 downloaded PDFs exceeded GROBID's
  upload size limit ("Payload Too Large", files ranging 21-82MB) and
  were excluded without replacement.
- **One mistyped non-article notice**: `10.1002/ece3.8917`, a one-
  sentence erratum, was typed as `journal-article` in CrossRef with a
  title field containing only a non-breaking space -- invisible to the
  title-pattern filter, which matches on text. Found during a
  full-corpus audit (near-zero extracted text) and replaced with a
  same-year resample (`10.1002/ece3.9322`).
- **DOIs**: GROBID's header-extracted DOI was unreliable for 34
  articles; all affected `doi` values in `ece3.rds` and `manifest.csv`
  have been overwritten with the verified DOI from the original
  CrossRef sample.
- 10 articles have real, substantial body text but GROBID failed to
  extract a title from the PDF; for these, the title was backfilled
  directly from CrossRef's bibliographic record for that DOI.
- Final year coverage: 2011 (78), 2012 (94), 2013 (99), 2014 (100), 2015
  (100), 2016 (100), 2017 (100), 2018 (100), 2019 (100), 2020 (100), 2021
  (98), 2022 (98), 2023 (95), 2024 (94), 2025 (96), 2026 (91).

## Publisher XML

Added 2026-12-03. `ece3_xml.zip` holds the publisher's full-text XML (JATS) of 1,536 of the 1,543 papers in `ece3.rds`, named like the PDFs (`ece3.<id>.xml`). Of these, 1,527 come from PubMed Central (the XML that Wiley deposited there, obtained through NCBI's E-utilities) and 9 come from Europe PMC, for papers whose XML from NCBI held only the front matter (Europe PMC's version of the same PubMed Central XML has the text, but less of the funding, ORCID and statement tagging). Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

7 papers have no XML (`xml_missing.csv`): PubMed Central holds only their front matter, without body text.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `ece3_xml.rds`: all 1,536 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `ece3.rds`. Reading `ece3_xml.rds` needs metacheck 0.5.1 or later.

**The publisher's own version.** Next to it, `ece3_xml_publisher.zip` holds the XML of 1,509 of the 1,536 papers as the publisher itself serves it, from Wiley's website (`onlinelibrary.wiley.com/doi/full-xml/<DOI>`, downloaded with a real browser), and `ece3_xml_publisher.rds` is the paper list metacheck 0.5.1.6 read from these files (all 1,509 valid against metacheck's paper format; `ece3_xml_publisher_read.csv` has one row per file). The paper ids are the same as in `ece3_xml.rds`, so the two versions of a paper can be put side by side. For 27 papers Wiley's site returned "not found": 26 are "Issue Information" pages (an issue's front matter), and one is an article (`10.1002/ece3.2695`), for which only PMC's version exists. Wiley's own XML has more funding information than PMC's version; PMC's version has more DOIs in the reference lists. No version has everything: see "One paper, several XML versions" in `downloading_articles.md`.

```
Rscript build_xml.R ece3 --out <folder>
Rscript read_xml.R --manifest <folder>/ece3/read_manifest.csv --xml <folder>/ece3/jats --out <folder>/ece3 --name ece3_xml
```

## Converted again on 2026-12-23

Release `ece3-2026-12-25` replaces `ece3-2026-06-21`. All 1,543 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `ece3.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `ece3_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 34 papers. The title is that of `manifest.csv` in 8 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `ece3.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `ece3.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 76 t- and F-tests (was 71), `all_p_values` 16,181 p-values (was 12,316), and `stat_effect_size` looks at 873 tests (was 810). Of these p-values, 285 stand in the notes below tables (was 21), which metacheck now reads from GROBID's files. At least 132 of these 285 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 15,896 p-values (was 12,295). 76 p-values of the previous `ece3.rds`, in 18 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 54 in tables or legends, 22 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `ece3_xml.rds` (1,536 papers), `ece3_xml_publisher.rds` (1,509 papers). `papers_load("ece3")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("ece3", version = "grobid")` loads `ece3.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name ece3
Rscript finalize_rds.R <folder>/ece3.rds <previous ece3.rds> ece3/manifest.csv <new ece3.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('ece3')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('ece3_xml')  # read from the publisher's XML
papers_pub <- metacheck::papers_load('ece3_xml_publisher')  # the publisher's own XML
```
