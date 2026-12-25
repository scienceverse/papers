# Animal Cognition corpus, 2024-2026

A corpus of the 257 articles with full text published in *Animal Cognition* (Springer) since the journal became fully open access in 2024, each as the full-text XML (JATS) that the publisher deposited in PubMed Central.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per article: DOI, paper id, title, year, volume, issue, the XML's article type, licence, the number of sections and references, and the name of its XML file |
| `excluded.csv` | One row per item left out of the corpus, with the reason (see below) |
| `metadata.json` | Dublin Core metadata for this corpus |
| `animcog_xml.zip` | The full-text XML (JATS), `<paper id>.xml` (GitHub Release asset) |
| `animcog_xml.rds` | metacheck paperlist read from the XML (GitHub Release asset) |
| `animcog_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it read (GitHub Release asset) |

The paper id is the DOI with every character other than a letter or digit replaced by `_`. The scripts are in the repository root: `pmc_build.R` and `read_xml.R`.

## Coverage

- **Journal**: Animal Cognition (ISSN 1435-9448)
- **Publisher**: Springer
- **Years**: 2024-2026
- **Papers**: 257 (231 research articles, 20 review articles, 3 letters, 2 brief reports, 1 editorial)
- **Licence**: All open access under a Creative Commons licence; check each article's licence (in its XML) before reuse
- **Source of the XML**: PubMed Central

## How this corpus was built

1. NCBI's E-utilities: every article of the journal (ISSN 1435-9448) in PubMed Central published from 2024 on: 275 articles (`pmc_build.R animcog 1435-9448 list 2024`).
2. Their XML from PubMed Central, 20 articles a request (`... fetch`). All 275 were downloaded on 21 December 2026.
3. `... manifest` kept the articles with full text that are not notices, wrote `manifest.csv` and `excluded.csv`, and made the zip file.
4. The XML files were read with metacheck's `read()` (metacheck 0.6.1.2, `read_xml.R`), which made `animcog_xml.rds`.

```
Rscript pmc_build.R animcog 1435-9448 list 2024
Rscript pmc_build.R animcog 1435-9448 fetch
Rscript pmc_build.R animcog 1435-9448 manifest
Rscript read_xml.R --manifest animcog/manifest.csv --xml ../animcog_corpus/xml --out ../animcog_corpus --name animcog_xml
```

## Known gaps and data-quality notes

18 of the 275 items are left out (`excluded.csv`): 16 corrections, 1 editorial and 1 letter without full text in the XML.

**Earlier years.** Animal Cognition was a subscription journal until 2023. PubMed Central has only some of its earlier articles (the open-access ones and authors' manuscripts: from 0 to 64 a year in 2002-2023, of 18-146 published), and the Springer Nature Open Access API gives only the open-access ones. The subscription articles' XML is available only under a separate text-mining agreement with Springer Nature. So the corpus starts in 2024, when PubMed Central has every article (85 of 85 in 2024, 109 of 109 in 2025).

- **Reading.** All 257 files were read, all are valid against metacheck's paper format, and each gives its own DOI. The median article has 8105 words, 22 sections and 60 references.

## Read again on 2026-12-25

Release `animcog-2026-12-25` replaces `animcog-2026-12-21`. The XML files are the same; they were read again with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), which made `animcog_xml.rds` (257 papers). Where this README names another version of metacheck, it is that of the earlier releases.
