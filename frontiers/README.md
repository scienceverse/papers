# Frontiers in Psychology corpus

A stratified sample of 1000 articles published in *Frontiers in
Psychology* between 2017 and 2026, assembled for validation of AI and
text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/frontiers.<id>.pdf` | Original PDF files (1000 files) |
| `frontiers.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `frontiers_xml.zip` | The publisher's full-text XML (JATS), `frontiers.<id>.xml` (1,000 files, GitHub Release asset) |
| `frontiers_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `frontiers_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `frontiers_xml_publisher.zip` | The publisher's own version of the XML, `frontiers.<id>.xml` (1000 files, GitHub Release asset) |
| `frontiers_xml_publisher.rds` | metacheck paperlist read from the publisher's own version (GitHub Release asset) |
| `frontiers_xml_publisher_read.csv` | One row per file of the publisher's own version: whether metacheck read it, and counts of what it found (GitHub Release asset) |

## Coverage

- **Journal**: Frontiers in Psychology (ISSN 1664-1078)
- **Publisher**: Frontiers Media
- **Years**: 2017-2026 (target: 100 articles/year stratified random
  sample -- fully met, 100/100 every year)
- **Papers**: 1000
- **License**: CC-BY 4.0 (Frontiers is a fully open-access publisher,
  confirmed via CrossRef license sampling)

## How papers were processed

1. DOIs retrieved from CrossRef using ISSN 1664-1078, 2017-2026.
   Frontiers in Psychology has roughly 51,000 articles in total, far
   too many for a complete corpus, so this is a stratified random
   sample.
2. Non-research records (corrections, errata, editorial notices)
   excluded by title pattern
3. 100 articles randomly sampled per year
4. PDFs downloaded via the DOI -> Unpaywall OA check -> Europe PMC
   PMCID lookup -> `europepmc.org` direct-PDF route (Frontiers has
   strong Europe PMC deposit coverage)
5. PDFs converted to TEI-XML using GROBID 0.9
6. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **Several years initially came up short of the 100/year target**
  during the first download pass, due to a mix of an unresolved
  intermittent Unpaywall/Europe PMC API failure rate (see
  `downloading_articles.md` at the repo root) and a few CrossRef
  year-fetch glitches (some years briefly returned 0 results on a
  given query despite real articles existing -- resolved by
  re-querying). All gaps were closed by resampling replacement DOIs
  from the same year until 100/year was reached for every year,
  2017-2026.
- **60 articles had a garbled or missing GROBID-extracted DOI**: in
  most cases GROBID had extracted a DOI belonging to one of the
  article's own references instead of the article's own DOI (a known
  GROBID failure mode on some PDF layouts). All 60 were corrected
  using the verified CrossRef sample DOI.
- **4 articles** had real, substantial content but no
  GROBID-extracted title; backfilled from the CrossRef sample title.
- No duplicate DOIs, no duplicate article IDs, no thin-content
  papers (<1000 characters), and no non-article notices slipped
  through the title filter.

## Publisher XML

Added 2026-12-03. `frontiers_xml.zip` holds the publisher's full-text XML (JATS) of 1,000 of the 1,000 papers in `frontiers.rds`, named like the PDFs (`frontiers.<id>.xml`). All come from PubMed Central (the XML that Frontiers deposited there, obtained through NCBI's E-utilities). Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

Every paper has XML.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `frontiers_xml.rds`: all 1,000 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `frontiers.rds`. Reading `frontiers_xml.rds` needs metacheck 0.5.1 or later.

**The publisher's own version.** Next to it, `frontiers_xml_publisher.zip` holds the XML of all 1000 papers as the publisher itself serves it, from Frontiers' website (`.../articles/<DOI>/xml/nlm`), and `frontiers_xml_publisher.rds` is the paper list metacheck 0.5.1.6 read from these files (all 1000 valid against metacheck's paper format; `frontiers_xml_publisher_read.csv` has one row per file). The paper ids are the same as in `frontiers_xml.rds`, so the two versions of a paper can be put side by side. Frontiers' own XML has no funding tags; PMC's version has them. No version has everything: see "One paper, several XML versions" in `downloading_articles.md`.

```
Rscript build_xml.R frontiers --out <folder>
Rscript read_xml.R --manifest <folder>/frontiers/read_manifest.csv --xml <folder>/frontiers/jats --out <folder>/frontiers --name frontiers_xml
```

## Loading in R

```r
papers <- metacheck::papers_load('frontiers')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('frontiers_xml')  # read from the publisher's XML
papers_pub <- metacheck::papers_load('frontiers_xml_publisher')  # the publisher's own XML
```
