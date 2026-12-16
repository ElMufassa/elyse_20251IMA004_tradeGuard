# Normalization: raw data to Third Normal Form

Raw files (never edited): `data/raw/eurusd_hour.csv` (93,084 rows) and `data/raw/eurusd_news.csv` (1,133 rows).
All rows shown below are real rows from those files.

## 1. Entities identified

| Entity | Why it is an entity | Where it comes from |
|---|---|---|
| CURRENCY_PAIR | Every row describes EUR/USD, but the pair is never stored in a column | Implied by the file name and the dataset description |
| TIMEFRAME | Every price bar covers one hour, which is never stored in a column | Implied by the file name (`eurusd_hour`) |
| PRICE_BAR | One hourly bar of one pair | One row of `eurusd_hour.csv` |
| BAR_QUOTE | Each bar has a bid price set and an ask price set (a repeating group) | The columns BO..BCh and AO..ACh |
| NEWS_ARTICLE | One news article | One row of `eurusd_news.csv` |
| PHOTO_CREDIT | The agency named in the photo credit line at the start of an article, repeated in 987 articles | The `© Reuters.` / `© Bloomberg.` lines inside Article |

There is no many-to-many relationship in this data, so no junction table is needed.

---

## 2. Hourly prices (`eurusd_hour.csv`)

### UNF: the raw rows (exactly as stored)

| Date | Time | BO | BH | BL | BC | BCh | AO | AH | AL | AC | ACh |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2005-05-02 | 00:00 | 1.2852 | 1.2852 | 1.284 | 1.2844 | -0.0007999999999999119 | 1.2854 | 1.2854 | 1.2842 | 1.2846 | -0.0008000000000001339 |
| 2005-05-02 | 01:00 | 1.2844 | 1.2848 | 1.2839 | 1.2842 | -0.000199999999999978 | 1.2846 | 1.285 | 1.2841 | 1.2844 | -0.000199999999999978 |
| 2005-05-02 | 02:00 | 1.2843 | 1.2854 | 1.2841 | 1.2851 | 0.0007999999999999119 | 1.2845 | 1.2856 | 1.2843 | 1.2853 | 0.0008000000000001339 |

Problems: the same five facts (open, high, low, close, change) appear twice, once for the bid and once for the ask. The pair (EUR/USD) and the timeframe (one hour) are true for every row but are not stored anywhere. (Date, Time) is unique in all 93,084 rows, so it identifies a bar.

### 1NF: one row per bar per side

**Dependency removed: a repeating group.** The bid group (BO, BH, BL, BC, BCh) and the ask group (AO, AH, AL, AC, ACh) are the same attributes repeated across columns. Each row now holds one side only, and Date and Time are read as one bar time. Key: (bar time, side).

| Bar time | Side | Open | High | Low | Close | Change |
|---|---|---|---|---|---|---|
| 2005-05-02 00:00 | BID | 1.2852 | 1.2852 | 1.2840 | 1.2844 | -0.0008 |
| 2005-05-02 00:00 | ASK | 1.2854 | 1.2854 | 1.2842 | 1.2846 | -0.0008 |
| 2005-05-02 01:00 | BID | 1.2844 | 1.2848 | 1.2839 | 1.2842 | -0.0002 |
| 2005-05-02 01:00 | ASK | 1.2846 | 1.2850 | 1.2841 | 1.2844 | -0.0002 |

### 2NF: remove partial dependencies

To test 2NF we write the two implied facts into each row. The pair details and the timeframe depend only on the bar (part of the key), not on the side.

| Bar time | Side | Pair | Base | Quote | Timeframe | Minutes | Open | High | Low | Close | Change |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2005-05-02 00:00 | BID | EURUSD | EUR | USD | H1 | 60 | 1.2852 | 1.2852 | 1.2840 | 1.2844 | -0.0008 |
| 2005-05-02 00:00 | ASK | EURUSD | EUR | USD | H1 | 60 | 1.2854 | 1.2854 | 1.2842 | 1.2846 | -0.0008 |

**Dependency removed: a partial dependency.** Pair, base, quote, timeframe and minutes depend only on the bar time, not on the full key (bar time, side), so they move to a bar-level table. The prices stay in the side-level table because each side has its own prices.

PRICE_BAR (2NF)

| Bar time | Pair | Base | Quote | Timeframe | Minutes |
|---|---|---|---|---|---|
| 2005-05-02 00:00 | EURUSD | EUR | USD | H1 | 60 |
| 2005-05-02 01:00 | EURUSD | EUR | USD | H1 | 60 |
| 2005-05-02 02:00 | EURUSD | EUR | USD | H1 | 60 |

BAR_QUOTE (2NF)

| Bar time | Side | Open | High | Low | Close | Change |
|---|---|---|---|---|---|---|
| 2005-05-02 00:00 | BID | 1.2852 | 1.2852 | 1.2840 | 1.2844 | -0.0008 |
| 2005-05-02 00:00 | ASK | 1.2854 | 1.2854 | 1.2842 | 1.2846 | -0.0008 |
| 2005-05-02 01:00 | BID | 1.2844 | 1.2848 | 1.2839 | 1.2842 | -0.0002 |
| 2005-05-02 01:00 | ASK | 1.2846 | 1.2850 | 1.2841 | 1.2844 | -0.0002 |
| 2005-05-02 02:00 | BID | 1.2843 | 1.2854 | 1.2841 | 1.2851 | 0.0008 |
| 2005-05-02 02:00 | ASK | 1.2845 | 1.2856 | 1.2843 | 1.2853 | 0.0008 |

### 3NF: remove transitive dependencies

1. **Dependency removed: a transitive dependency.** In PRICE_BAR, Base and Quote depend on Pair (a non-key column), and Minutes depends on Timeframe (a non-key column). Pair details move to CURRENCY_PAIR and timeframe details to TIMEFRAME, and PRICE_BAR keeps only their keys.
2. **Dependency removed: a derived column (non-key depends on non-key).** In BAR_QUOTE, Change depends on Close and Open (Change = Close - Open). This held in all 93,084 bar rows for both sides, with 0 exceptions, so Change is dropped and can be calculated when needed.

CURRENCY_PAIR

| pair_id | pair_code | base_currency | quote_currency |
|---|---|---|---|
| 1 | EURUSD | EUR | USD |

TIMEFRAME

| timeframe_id | timeframe_code | duration_minutes |
|---|---|---|
| 1 | H1 | 60 |

PRICE_BAR (a surrogate key bar_id is added; pair + timeframe + bar time stays unique)

| bar_id | pair_id | timeframe_id | bar_datetime |
|---|---|---|---|
| 1 | 1 | 1 | 2005-05-02 00:00 |
| 2 | 1 | 1 | 2005-05-02 01:00 |
| 3 | 1 | 1 | 2005-05-02 02:00 |

BAR_QUOTE (key: bar_id + side)

| bar_id | side | open_price | high_price | low_price | close_price |
|---|---|---|---|---|---|
| 1 | BID | 1.2852 | 1.2852 | 1.2840 | 1.2844 |
| 1 | ASK | 1.2854 | 1.2854 | 1.2842 | 1.2846 |
| 2 | BID | 1.2844 | 1.2848 | 1.2839 | 1.2842 |
| 2 | ASK | 1.2846 | 1.2850 | 1.2841 | 1.2844 |
| 3 | BID | 1.2843 | 1.2854 | 1.2841 | 1.2851 |
| 3 | ASK | 1.2845 | 1.2856 | 1.2843 | 1.2853 |

---

## 3. News (`eurusd_news.csv`)

### UNF: the raw rows (Article shortened here; line breaks shown as ⏎)

| (blank header) | Date | Title | Article |
|---|---|---|---|
| 0 | 2019-01-18 | Forex - U.S. Dollar Rises as Consumer Optimism Falls | © Reuters.⏎Investing.com - The greenback picked up steam on Friday despite U.S. consumer optimism… |
| 1 | 2019-01-18 | Forex - Upbeat U.S. Data Can't Help Dollar as Sterling Reigns Supreme | © Reuters.⏎Investing.com – The U.S. dollar little changed Thursday as mostly upbeat… |
| 26 | 2019-01-09 | Could EUR/USD break higher | Some economists think the U.S. economy may have hit peak growth… |
| 136 | 2018-11-16 | HSBC's Bloom Doubles Down on Dollar as Morgan Stanley Calls Peak | © Bloomberg. David Bloom Photographer: Christopher Goodney/Bloomberg⏎(Bloomberg) -- One of the world's biggest dollar bulls is sticking to… |

Problems: the first column has no name and is only a row counter. The Article field mixes a photo credit line with the article text. The pair (EUR/USD) is implied by the file name.

### 1NF: one value per column

**Dependency removed: a non-atomic column.** Article holds several facts in one value (photo credit agency, photo caption and body text). It is split into three columns, and the row counter becomes the key article_id.

| article_id | publish_date | title | credit_agency | photo_caption | body_text |
|---|---|---|---|---|---|
| 1 | 2019-01-18 | Forex - U.S. Dollar Rises as Consumer Optimism Falls | Reuters | (none) | Investing.com - The greenback picked up steam on Friday… |
| 2 | 2019-01-18 | Forex - Upbeat U.S. Data Can't Help Dollar as Sterling Reigns Supreme | Reuters | (none) | Investing.com – The U.S. dollar little changed Thursday… |
| 27 | 2019-01-09 | Could EUR/USD break higher | (none) | (none) | Some economists think the U.S. economy may have hit peak growth… |
| 137 | 2018-11-16 | HSBC's Bloom Doubles Down on Dollar as Morgan Stanley Calls Peak | Bloomberg | David Bloom Photographer: Christopher Goodney/Bloomberg | (Bloomberg) -- One of the world's biggest dollar bulls is sticking to… |

Of the 1,133 articles, 977 have a Reuters credit, 10 have a Bloomberg credit and 146 have none.

### 2NF

The key is a single column (article_id), so a partial dependency is impossible and the table is already in 2NF.

### 3NF

**Dependency removed: a repeated descriptive value.** The agency name is typed out in 987 rows (977 times the same word "Reuters"). Storing it once in PHOTO_CREDIT removes the repeated text and prevents spelling variants. Strictly this is a lookup table rather than a classical transitive dependency. The pair EUR/USD is also written into the table as pair_id so each article is linked to CURRENCY_PAIR.

PHOTO_CREDIT

| credit_id | agency_name |
|---|---|
| 1 | Reuters |
| 2 | Bloomberg |

NEWS_ARTICLE (credit_id may be empty when there is no photo credit)

The article_id values shown are examples. Oracle generates the real values when the data is loaded, so they do not follow the raw row number.

| article_id | pair_id | credit_id | publish_date | title | photo_caption | body_text |
|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 2019-01-18 | Forex - U.S. Dollar Rises as Consumer Optimism Falls | (none) | Investing.com - The greenback picked up steam on Friday… |
| 2 | 1 | 1 | 2019-01-18 | Forex - Upbeat U.S. Data Can't Help Dollar as Sterling Reigns Supreme | (none) | Investing.com – The U.S. dollar little changed Thursday… |
| 27 | 1 | (none) | 2019-01-09 | Could EUR/USD break higher | (none) | Some economists think the U.S. economy may have hit peak growth… |
| 137 | 1 | 2 | 2018-11-16 | HSBC's Bloom Doubles Down on Dollar as Morgan Stanley Calls Peak | David Bloom Photographer: Christopher Goodney/Bloomberg | (Bloomberg) -- One of the world's biggest dollar bulls is sticking to… |

---

## 4. Final 3NF tables from the real data

| Table | Primary key | Foreign keys |
|---|---|---|
| CURRENCY_PAIR | pair_id | none |
| TIMEFRAME | timeframe_id | none |
| PRICE_BAR | bar_id | pair_id, timeframe_id |
| BAR_QUOTE | bar_id + side | bar_id |
| PHOTO_CREDIT | credit_id | none |
| NEWS_ARTICLE | article_id | pair_id, credit_id (optional) |

Relationships: one currency pair has many price bars; one timeframe has many price bars; one price bar has exactly two quotes (BID and ASK); one currency pair has many news articles; one photo credit appears on many articles, and an article may have none.

News dates have no time of day, so an article cannot be linked to a single bar; it is linked to the pair only.

---

## 5. Field mapping (every raw field)

| Raw file | Raw field | Target table.column | Conversion or reason |
|---|---|---|---|
| hour | Date + Time | PRICE_BAR.bar_datetime | Combine two text columns into one TIMESTAMP |
| hour | BO, BH, BL, BC | BAR_QUOTE.open_price, high_price, low_price, close_price (side = BID) | Text to NUMBER, round away the floating-point noise |
| hour | AO, AH, AL, AC | BAR_QUOTE.open_price, high_price, low_price, close_price (side = ASK) | Text to NUMBER, round |
| hour | BCh, ACh | Dropped | Always equal Close - Open (0 exceptions in 93,084 rows); 92,380 and 92,397 values carry floating-point noise |
| hour | (implied) EUR/USD | CURRENCY_PAIR | Create one row |
| hour | (implied) one hour | TIMEFRAME | Create one row |
| news | (blank header column) | Dropped | Row counter only; replaced by article_id |
| news | Date | NEWS_ARTICLE.publish_date | Text to DATE |
| news | Title | NEWS_ARTICLE.title | Trim; merge "Forex- " into "Forex - " (83 titles). Repeated titles are kept because the articles have different text, also when the date is the same (2 cases after cleaning) |
| news | Article, first line "© Agency." | PHOTO_CREDIT.agency_name | Extract the agency name; 146 articles have none |
| news | Article, rest of the first line | NEWS_ARTICLE.photo_caption | Extract the caption; empty when the line is only the agency |
| news | Article, remaining lines | NEWS_ARTICLE.body_text | Keep as large text (up to 5,176 characters, line breaks, non-ASCII characters) |
| news | (implied) EUR/USD | NEWS_ARTICLE.pair_id | Set to the EUR/USD row |

---

## 6. Class demonstration: one record

The raw record `2005-05-02, 00:00, 1.2852, 1.2852, 1.284, 1.2844, -0.00079..., 1.2854, 1.2854, 1.2842, 1.2846, -0.00080...` ends up as:

| Raw value | Where it ends up |
|---|---|
| 2005-05-02 and 00:00 | PRICE_BAR.bar_datetime = 2005-05-02 00:00 (bar_id 1) |
| 1.2852, 1.2852, 1.2840, 1.2844 | BAR_QUOTE, bar_id 1, side BID: open, high, low, close |
| 1.2854, 1.2854, 1.2842, 1.2846 | BAR_QUOTE, bar_id 1, side ASK: open, high, low, close |
| -0.0008 (both change columns) | Dropped; recalculated as close - open |
| EUR/USD and "hourly" (not stored in the row) | CURRENCY_PAIR row 1 and TIMEFRAME row 1, referenced by pair_id and timeframe_id in PRICE_BAR |

