# Evaluation results

Written by `just eval` (`python -m company_recs.eval`) from the companies in Postgres.

- **Ground truth:** a neighbour is relevant when its category equals the query's.
- **Queries:** 1855 active companies with a description longer than 10 characters. Left out: 98 with no category, 0 whose category has no other active member.
- **Candidates:** 1992 active companies with an embedding, the set the API recommends from.
- **Metrics:** k = 4. P@4 is the fraction of the 4 neighbours that are relevant; NDCG@4 uses binary relevance and a 1 / log2(rank + 1) discount; MRR is 1 / rank of the first relevant neighbour in the top 4, else 0. All are means over the queries.
- **Retrievers:** `random` (seed 20261125); `hashed-bow` (SHA-256 token hashing into 384 buckets, exact cosine); `bge-small` (BAAI/bge-small-en-v1.5, the stored embeddings through the API's SQL and HNSW index). For both of the last two, equal scores go to the lower id.

| Retriever | P@4 | NDCG@4 | MRR | N |
|---|---:|---:|---:|---:|
| random | 0.0880 | 0.0891 | 0.1740 | 1855 |
| hashed-bow | 0.9454 | 0.9397 | 0.9554 | 1855 |
| bge-small | 0.9350 | 0.9293 | 0.9447 | 1855 |

## Without exact-text twins

1651 of the 1855 queries have at least 4 other companies with exactly the same description, so the table above mostly measures whether a retriever finds those. Here each query's twins are removed from its candidates and from the ideal ranking for NDCG@4, which shows how well a retriever does beyond string matching.

| Retriever | P@4 | NDCG@4 | MRR | N |
|---|---:|---:|---:|---:|
| random | 0.0825 | 0.0820 | 0.1580 | 1855 |
| hashed-bow | 0.3344 | 0.3385 | 0.3695 | 1855 |
| bge-small | 0.5108 | 0.5167 | 0.5634 | 1855 |

## Sample queries

Top 4 from `bge-small`, with equal scores in id order.

### SYN-000010 · Murni Kirana Farm Trading

Agriculture · Perak · "Oil palm plantation and fresh fruit bunch supply"

| # | Name | Category | State | Score |
|---:|---|---|---|---:|
| 1 | Delima Everbright Tani Sdn. Bhd. | Agriculture | Kuala Lumpur | 1.0000 |
| 2 | Murni Sejahtera Farm Trading | Agriculture | Johor | 1.0000 |
| 3 | Sejahtera Sejahtera Farm Sdn. Bhd. | Agriculture | Kuala Lumpur | 1.0000 |
| 4 | Seri Golden Ladang Sdn. Bhd. | Agriculture | Kuala Lumpur | 1.0000 |

### SYN-000024 · Gemilang Prima Learning Sdn. Bhd.

Education · Selangor · "Pusat tuisyen untuk pelajar sekolah rendah dan menengah"

| # | Name | Category | State | Score |
|---:|---|---|---|---:|
| 1 | Everbright Sejahtera Pendidikan Sdn. Bhd. | Education | Melaka | 1.0000 |
| 2 | Sejahtera Seri Learning Enterprise | Education | Kedah | 1.0000 |
| 3 | Prima Maju Learning Trading | Education | Pahang | 1.0000 |
| 4 | Bestari Golden Learning PLT | Education | Pahang | 1.0000 |

### SYN-000025 · Sejahtera Mega Resort Sdn. Bhd.

Hospitality · Kuala Lumpur · "Boutique hotel in Kuantan"

| # | Name | Category | State | Score |
|---:|---|---|---|---:|
| 1 | Sinar Everbright Travel Trading | Hospitality | Selangor | 1.0000 |
| 2 | Pacific Pacific Travel Sdn. Bhd. | Hospitality | Kuala Lumpur | 1.0000 |
| 3 | Unity Golden Homestay Sdn. Bhd. | Hospitality | — | 1.0000 |
| 4 | Jaya Unity Resort PLT | Hospitality | Sarawak | 1.0000 |

### SYN-000012 · Mutiara Teguh Precision Trading

Manufacturing · Johor · "Pengeluaran sarung tangan getah untuk eksport"

| # | Name | Category | State | Score |
|---:|---|---|---|---:|
| 1 | Gemilang Global Manufacturing Sdn. Bhd. | Manufacturing | Sarawak | 1.0000 |
| 2 | Teguh Seri Precision Trading | Manufacturing | Kuala Lumpur | 1.0000 |
| 3 | Bestari Bestari Manufacturing Sdn. Bhd. | Manufacturing | Selangor | 1.0000 |
| 4 | Bestari Cahaya Precision Sdn. Bhd. | Manufacturing | Kuala Lumpur | 1.0000 |

### SYN-000017 · Maju Cahaya Care PLT

Healthcare · Selangor · "Community pharmacy and health supplements"

| # | Name | Category | State | Score |
|---:|---|---|---|---:|
| 1 | Indah Harmoni Medical Enterprise | Healthcare | Kuala Lumpur | 1.0000 |
| 2 | Teguh Teguh Klinik Enterprise | Healthcare | Terengganu | 1.0000 |
| 3 | Indah Global Medical PLT | — | Kuala Lumpur | 1.0000 |
| 4 | Golden Teguh Pharmacy Sdn. Bhd. | Healthcare | Perlis | 1.0000 |
