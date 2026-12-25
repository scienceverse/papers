# Humanities and Social Sciences Communications corpus, 2020-2026

A corpus of the 8,080 articles with full text published in *Humanities and Social Sciences Communications* (Palgrave Macmillan, Springer Nature) from 2020 to 2026, each as the publisher's full-text XML (JATS) from the Springer Nature Open Access API. The journal is fully open access.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per article: DOI, paper id, title, year, volume, issue, the XML's article type, licence, the number of sections and references, and the name of its XML file |
| `excluded.csv` | One row per item left out of the corpus, with the reason (see below) |
| `metadata.json` | Dublin Core metadata for this corpus |
| `hssc_xml.zip` | The full-text XML (JATS), `<paper id>.xml` (GitHub Release asset) |
| `hssc_xml.rds` | metacheck paperlist read from the XML (GitHub Release asset) |
| `hssc_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it read (GitHub Release asset) |

The paper id is the DOI with every character other than a letter or digit replaced by `_`. The scripts are in the repository root: `springer_oa_build.R` and `read_xml.R`.

## Coverage

- **Journal**: Humanities and Social Sciences Communications (ISSN 2662-9992)
- **Publisher**: Springer Nature (Palgrave Macmillan)
- **Years**: 2020-2026
- **Papers**: 8,080 (7,570 research articles, 387 review articles, 116 commentaries, 7 others)
- **Licence**: All open access: 4,124 under CC BY-NC-ND 4.0 and 3,956 under CC BY 4.0 (`license` in the manifest)
- **Source of the XML**: the Springer Nature Open Access API

## How this corpus was built

1. The Springer Nature Open Access API (`api.springernature.com/openaccess/jats`), queried by the journal's ISSN, 25 records a request, one request a second (`springer_oa_build.R hssc 2662-9992 fetch`): 9,302 records on 21 December 2026 (373 requests; the free key allows about 500 a day). A record is kept only when it has a body: 8,306 articles.
2. `... manifest` kept the articles that are not notices, wrote `manifest.csv` and `excluded.csv`, and made the zip file. An item counts as full text when its XML has sections, or (without sections) at least 10 paragraphs.
3. The XML files were read with metacheck's `read()` (metacheck 0.6.1.2, `read_xml.R`), which made `hssc_xml.rds`.

```
Rscript springer_oa_build.R hssc 2662-9992 fetch
Rscript springer_oa_build.R hssc 2662-9992 manifest
Rscript read_xml.R --manifest hssc/manifest.csv --xml ../hssc_corpus/xml --out ../hssc_corpus --name hssc_xml
```

## Known gaps and data-quality notes

- **Records without a body.** About 1,000 of the API's 9,302 records have no body: they are accepted manuscripts that Springer Nature publishes online before the edited version (`article-version` "accepted-manuscript"), most of them from the last months of 2026. Their text is only in the PDF; they are not in the corpus, and come in when the API gives the edited version. Compared with Crossref, the corpus has 95-98% of each year's items for 2020-2025 (178 of 186, 311 of 332, 441 of 468, 953 of 981, 1,694 of 1,761, 2,076 of 2,118) and 91% for 2026 (2,427 of 2,678); the rest are mostly these previews and the notices below.
- **Left out** (`excluded.csv`): 226 of the 8,306 articles with a body: 205 corrections, 20 retraction notices and 1 item without full text.
- **PubMed Central** has only a small part of this journal (from 4 to 108 articles a year), so the publisher's API is used.

- **Reading.** All 8080 files were read, all are valid against metacheck's paper format, and each gives its own DOI. The median article has 9489 words, 29 sections and 64 references.

## Read again on 2026-12-25

Release `hssc-2026-12-25` replaces `hssc-2026-12-21`. The XML files are the same; they were read again with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), which made `hssc_xml.rds` (8,080 papers). Where this README names another version of metacheck, it is that of the earlier releases.
