# Journal of Cognition corpus

A complete corpus of 447 open-access articles published in *Journal of
Cognition* from 2017 to 2026, assembled for validation of AI and
text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI, title, year, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/joc.<id>.pdf` | Original PDF files (447 files) |
| `joc.rds` | Compiled metacheck paperlist, read from GROBID's conversion of the PDFs (GitHub Release asset) |
| `joc_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (447 files, GitHub Release asset) |
| `joc_xml.zip` | The publisher's full-text XML (JATS), `joc.<id>.xml` (447 files, GitHub Release asset) |
| `joc_xml.rds` | metacheck paperlist read from the publisher's XML (GitHub Release asset) |
| `joc_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `joc_xml_publisher.zip` | The publisher's own version of the XML, `joc.<id>.xml` (446 files, GitHub Release asset) |
| `joc_xml_publisher.rds` | metacheck paperlist read from the publisher's own version (GitHub Release asset) |
| `joc_xml_publisher_read.csv` | One row per file of the publisher's own version: whether metacheck read it, and counts of what it found (GitHub Release asset) |
| `xml_missing.csv` | The papers without XML, and why |

## Coverage

- **Journal**: Journal of Cognition (ISSN 2514-4820)
- **Publisher**: Ubiquity Press, on behalf of the Society for Cognitive
  Studies (fully open access)
- **Years**: 2017-2026
- **Papers**: 447 (complete corpus, out of 457 total CrossRef DOIs)
- **License**: CC-BY 4.0

## How papers were processed

1. DOIs retrieved from CrossRef using ISSN 2514-4820, 2017-2026
2. Non-research records (corrections, errata, editorial notices)
   excluded by title pattern
3. The journal's OJS (Open Journal Systems) platform serves PDFs at
   URLs that Unpaywall does not resolve correctly for this journal --
   Unpaywall's reported `url_for_pdf` (a `.../galley/{id}/download/`
   shortcut) redirects to the generic articles-listing page, not the
   actual PDF. Instead, each article's landing page
   (`journalofcognition.org/articles/{doi}`) was fetched directly and
   the real PDF `href` extracted from its HTML
4. PDFs converted to TEI-XML using GROBID 0.9
5. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **2 articles excluded before conversion**: `joc.84`'s PDF returned an
  `AccessDenied` error directly from the publisher's Google Cloud Storage
  bucket (the object itself appears to lack public read access -- not a
  transient issue, confirmed on repeated attempts); `joc.136` had the same
  OJS landing-page link broken but was recovered via its Europe PMC
  deposit (`PMC7792471`) instead.
- **1 article excluded after download**: `joc.316`'s PDF exceeded
  GROBID's upload size limit ("Payload Too Large"). Since this is a
  complete corpus (not a stratified sample), this article was excluded
  rather than resampled -- the corpus's value is being the full set of
  what's actually retrievable and convertible, not hitting an exact count.
- **DOIs**: GROBID's header-extracted DOI was missing or wrong for 5
  articles (one had picked up an unrelated *Behavior Research Methods*
  DOI from a citation in the references instead of the article's own).
  All 5 have been overwritten with the verified DOI from the original
  CrossRef sample.
- **Titles**: 10 articles have real, substantial body text (3K-186K
  characters) but GROBID failed to extract a title from the PDF (one
  extracted a running-header string instead of the real title). All 10
  titles have been backfilled from CrossRef's bibliographic record for
  that DOI.
- Final corpus: 447 of 457 total CrossRef-registered articles (8 excluded
  as non-research notices by the title filter, 2 inaccessible PDFs, 1
  oversized PDF).

## Publisher XML

Added 2026-12-03. `joc_xml.zip` holds the publisher's full-text XML (JATS) of all 447 papers in `joc.rds`, named like the PDFs (`joc.<id>.xml`). Of these, 444 come from PubMed Central (the XML that Ubiquity Press deposited there, obtained through NCBI's E-utilities) 1 from the XML link that Ubiquity Press registered with Crossref, and 2 (`joc.joc64`, `joc.joc66`, which are not in PubMed Central) from the XML link on the article page (`jats_source` "page"). The article page links a proof, not the final version, so it is used only for papers PubMed Central lacks. Each file was kept only when it gives the paper's own DOI and has a body. The columns `jats_file` and `jats_source` of `manifest.csv` name each paper's file and where it came from.

Every paper has XML.

The files were read with metacheck 0.5.1.6's `read()` by `read_xml.R` (in the root of this repository), which made `joc_xml.rds`: all 447 files were read, and all are valid against metacheck's paper format. The paper ids are the same as in `joc.rds`. Reading `joc_xml.rds` needs metacheck 0.5.1 or later.

**The publisher's own version.** Next to it, `joc_xml_publisher.zip` holds the XML of 446 of the 447 papers as the publisher itself serves it, from the XML link on Ubiquity Press's article page, and `joc_xml_publisher.rds` is the paper list metacheck 0.5.1.6 read from these files (all 446 valid against metacheck's paper format; `joc_xml_publisher_read.csv` has one row per file). The paper ids are the same as in `joc_xml.rds`, so the two versions of a paper can be put side by side. These are proofs, not the final versions: 3 of 444 compared article numbers differ from the final ones, and they have fewer funding and data availability statements. `joc.joc136` is missing: the publisher refused its file (HTTP 403) on 2026-12-03. No version has everything: see "One paper, several XML versions" in `downloading_articles.md`.

```
Rscript build_xml.R joc --out <folder>
Rscript read_xml.R --manifest <folder>/joc/read_manifest.csv --xml <folder>/joc/jats --out <folder>/joc --name joc_xml
```

## Converted again on 2026-12-23

Release `joc-2026-12-25` replaces `joc-2026-06-20`. All 447 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `joc.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `joc_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 5 papers. The title is that of `manifest.csv` in 17 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `joc.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `joc.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 3,843 t- and F-tests (was 3,717), `all_p_values` 8,265 p-values (was 7,521), and `stat_effect_size` looks at 4,560 tests (was 4,424). Of these p-values, 52 stand in the notes below tables (was 14), which metacheck now reads from GROBID's files. At least 31 of these 52 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 8,213 p-values (was 7,507). 5 p-values of the previous `joc.rds`, in 3 papers, also in the publisher's XML, are no longer found, as the passage is missing from GROBID 0.9.1's file or written differently there: 2 in tables or legends, 3 elsewhere (running text, abstract). The version read from the publisher's XML has these passages.
- The XML files are the same as in the earlier releases, and were read again with metacheck 0.6.1.32: `joc_xml.rds` (447 papers), `joc_xml_publisher.rds` (446 papers). `papers_load("joc")` loads the XML version from metacheck 0.6.1.22 on; `papers_load("joc", version = "grobid")` loads `joc.rds`.

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name joc
Rscript finalize_rds.R <folder>/joc.rds <previous joc.rds> joc/manifest.csv <new joc.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('joc')          # read from GROBID's conversion of the PDFs
papers_xml <- metacheck::papers_load('joc_xml')  # read from the publisher's XML
papers_pub <- metacheck::papers_load('joc_xml_publisher')  # the publisher's own XML
```
