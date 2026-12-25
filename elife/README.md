# eLife corpus

A stratified sample of 1000 articles published in *eLife* between 2017
and 2026, assembled for validation of AI and text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/elife.<id>.pdf` | Original PDF files (1000 files, split across 3 zip parts) |
| `elife.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `elife_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (1,000 files, GitHub Release asset) |
| `elife_xml.zip` | The publisher's full-text XML (JATS), `elife.<id>.xml` (1,000 files, GitHub Release asset) |
| `elife_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `elife_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `elife_xml_publisher.zip` | The publisher's own version of the XML, `elife.<id>.xml` (1000 files, GitHub Release asset) |
| `elife_xml_publisher.rds` | metacheck paperlist read from the publisher's own version (GitHub Release asset) |
| `elife_xml_publisher_read.csv` | One row per file of the publisher's own version: whether metacheck read it, and counts of what it found (GitHub Release asset) |

## Coverage

- **Journal**: eLife (ISSN 2050-084X)
- **Publisher**: eLife Sciences Publications
- **Years**: 2017-2026 (target: 100 articles/year stratified random
  sample -- fully met)
- **Papers**: 1000
- **License**: CC-BY 4.0 (eLife is a fully open-access publisher,
  confirmed via CrossRef license sampling -- three license records per
  article: vor/am/tdm all CC-BY)

## How papers were processed

1. DOIs retrieved from CrossRef using ISSN 2050-084X, 2017-2026
2. Non-research records excluded by title pattern
3. 100 articles randomly sampled per year
4. PDFs downloaded via the DOI -> Unpaywall OA check -> Europe PMC
   PMCID lookup -> europepmc.org direct-PDF route, with a fallback to
   scraping the signed direct-download link from the elifesciences.org
   article landing page when Europe PMC had no deposit
5. PDFs converted to TEI-XML using GROBID 0.9
6. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **eLife uses a "Reviewed Preprint" versioning scheme** for some
  articles: a DOI like `10.7554/eLife.88799` can have a separate,
  distinctly-registered DOI `10.7554/eLife.88799.3` for a specific
  reviewed-preprint revision. This required normalizing DOIs (stripping
  the version suffix) both when constructing the elifesciences.org
  landing-page URL (the URL has no version suffix) and when checking
  for duplicate articles during resampling -- an earlier resampling
  pass missed this normalization and briefly introduced a duplicate
  article under two different DOI registrations, caught and corrected
  before publishing.
- **The elifesciences.org landing-page scrape required three
  iterations to become reliable.** What initially looked like ordinary
  intermittent API flakiness (the same failure pattern documented for
  Unpaywall/Europe PMC elsewhere in this project) turned out to be
  three separate deterministic bugs: (1) the version-suffix DOI issue
  above causing 404s on the landing page URL itself; (2) the page
  links several PDFs (the article, a combined figures supplement, and
  per-figure source-data files) and an unanchored filename pattern
  could pick up a supplementary-data file instead of the article; (3)
  R's default regex engine occasionally mis-located the match start by
  one byte on certain UTF-8 pages, truncating the extracted URL's
  scheme (`ttps://` instead of `https://`) -- fixed with `perl = TRUE`.
  All three were root-caused and fixed; the corpus's PDFs were spot-
  checked afterward (page count, embedded title metadata) to confirm
  none were affected by the supplementary-data substitution bug before
  it was fixed (it wasn't -- the version-suffix bug had been blocking
  those specific DOIs from ever reaching that code path).
- **14 articles' PDFs exceeded GROBID's upload size limit** ("Payload
  Too Large") across the full build; each was resampled from the same
  year's CrossRef pool until a replacement was found, keeping year
  balance close to the 100/year target (final: 2024 at 101, 2026 at 99,
  all other years at exactly 100 -- a one-slot variance from a
  resample that drew its replacement from an adjacent year's pool).
- **441 articles** had a missing, garbled, or version-suffix-only
  differing GROBID-extracted DOI; corrected from the verified CrossRef
  sample DOI. **23 articles** had real, substantial content but no
  GROBID-extracted title (common for eLife's short "Insight" commentary
  pieces); backfilled from the CrossRef sample title.

## Publisher XML

Added 2026-12-03. `elife_xml.zip` holds the publisher's full-text XML (JATS) of 1,000 of the 1,000 papers in `elife.rds`, named like the PDFs (`elife.<id>.xml`). Of these, 849 come from PubMed Central (the XML that eLife deposited there, obtained through NCBI's E-utilities) and 151 come from the XML link that eLife registered with Crossref. Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

Every paper has XML.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `elife_xml.rds`: all 1,000 files were read, and all are valid against metacheck's paper format. For 151 papers, eLife's reviewed preprints, metacheck reports the article's DOI without the version (`10.7554/eLife.88799`), while the manifest gives the version DOI (`10.7554/elife.88799.3`); the XML holds both. The paper ids are the same as in `elife.rds`. Reading `elife_xml.rds` needs metacheck 0.5.1 or later.

**The publisher's own version.** Next to it, `elife_xml_publisher.zip` holds the XML of all 1000 papers as the publisher itself serves it, from the XML link eLife registers with Crossref (`cdn.elifesciences.org`), and `elife_xml_publisher.rds` is the paper list metacheck 0.5.1.6 read from these files (all 1000 valid against metacheck's paper format; `elife_xml_publisher_read.csv` has one row per file). The paper ids are the same as in `elife_xml.rds`, so the two versions of a paper can be put side by side. eLife's own XML has less text than PMC's version in most papers (183 of 200 compared). No version has everything: see "One paper, several XML versions" in `downloading_articles.md`.

```
Rscript build_xml.R elife --out <folder>
Rscript read_xml.R --manifest <folder>/elife/read_manifest.csv --xml <folder>/elife/jats --out <folder>/elife --name elife_xml
```

## Converted again on 2026-12-23

Release `elife-2026-12-25` replaces `elife-2026-06-21`. All 1,000 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `elife.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `elife_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 423 papers. The title is that of `manifest.csv` in 30 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `elife.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `elife.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 1,187 t- and F-tests (was 1,148), `all_p_values` 17,421 p-values (was 16,852), and `stat_effect_size` looks at 1,899 tests (was 1,752). Of these p-values, 58 stand in the notes below tables (was 2), which metacheck now reads from GROBID's files. At least 25 of these 58 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 17,363 p-values (was 16,850). 760 p-values of the previous `elife.rds`, in 99 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 718 in tables or legends, 42 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `elife_xml.rds` (1,000 papers), `elife_xml_publisher.rds` (1,000 papers). `papers_load("elife")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("elife", version = "grobid")` loads `elife.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name elife
Rscript finalize_rds.R <folder>/elife.rds <previous elife.rds> elife/manifest.csv <new elife.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('elife')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('elife_xml')  # read from the publisher's XML
papers_pub <- metacheck::papers_load('elife_xml_publisher')  # the publisher's own XML
```
