# Dataset card: EUR USD Forex Pair Historical Data

## 1. Source
| Item | Detail |
|---|---|
| Title | EUR USD Forex Pair Historical Data (2002 - 2020), "Historical Data from Oanda" |
| Author | Imetomi (Kaggle) |
| Link | https://www.kaggle.com/datasets/imetomi/eur-usd-forex-pair-historical-data-2002-2019 |
| Licence | GNU Affero General Public License v3 (19 November 2007), as shown on the Kaggle page |
| Original sources | Prices from Oanda Brokerage, downloaded through QuantConnect; news from Investing.com (as stated on the Kaggle page) |
| Date collected | 13 December 2026 |
| Personal data | None. The files contain market prices and news articles only |

## 2. Files used (stored unchanged in `data/raw/`)
| File | Format | Size | Records | Columns |
|---|---|---|---|---|
| `eurusd_hour.csv` | CSV, comma-separated, header row | 12.12 MB | 93,084 | 12 |
| `eurusd_news.csv` | CSV, comma-separated, header row, quoted multi-line text | 2.48 MB | 1,133 | 4 |

The minute file (`eurusd_minute.csv`, about 5.6 million rows) is not included because it exceeds GitHub's 100 MB file limit.

## 3. What one record represents
- **`eurusd_hour.csv`:** one hourly price bar for EUR/USD: the open, high, low and close of the bid price and of the ask price for one hour, plus the change over that hour.
- **`eurusd_news.csv`:** one news article about the forex market: its publication date, title and full text.

### Columns
| File | Column | Meaning |
|---|---|---|
| hour | Date, Time | Date (YYYY-MM-DD) and hour (HH:MM) of the bar, stored as two text columns |
| hour | BO, BH, BL, BC | Bid open, high, low, close |
| hour | BCh | Bid change over the hour |
| hour | AO, AH, AL, AC | Ask open, high, low, close |
| hour | ACh | Ask change over the hour |
| news | (unnamed first column) | Row number |
| news | Date, Title, Article | Publication date, headline, full article text |

## 4. Quality report (counts only; nothing has been fixed)

### `eurusd_hour.csv` (93,084 records)
| Check | Result |
|---|---|
| Missing or blank values (all 12 columns) | 0 |
| Exact duplicate rows | 0 |
| Duplicate (Date, Time) pairs | 0 |
| Dates or times that cannot be parsed | 0 |
| Rows where ask is lower than bid (open, high, low or close) | 0 |
| Rows where high is lower than low (bid or ask) | 0 |
| Rows where open or close lies outside the high-low range | 0 |
| Zero or negative prices | 0 |
| Date range actually present | 2005-05-02 to 2020-04-29 (the Kaggle title says 2002) |
| Date and time stored as two separate text columns | 93,084 rows |
| BCh values with more than 6 decimal places (floating-point noise, e.g. -0.0007999999999999119) | 92,380 |
| ACh values with more than 6 decimal places | 92,397 |
| Prices with up to 16 decimal places | present (e.g. minimum BO is 1.0355299999999998) |
| Rows where BCh differs from BC - BO | 0 (BCh is fully derived from BC and BO) |
| Rows where ACh differs from AC - AO | 0 (ACh is fully derived from AC and AO) |
| Distinct bid-ask spreads at the open | 125 |
| Dates with fewer than 24 hourly rows | 1,590 of 4,672 dates |
| Rows on each weekday (Mon, Tue, Wed, Thu, Fri, Sun) | 18,623 / 18,607 / 18,621 / 18,626 / 16,553 / 2,054; none on Saturday |

### `eurusd_news.csv` (1,133 records)
| Check | Result |
|---|---|
| Missing or blank values (all 4 columns) | 0 |
| Exact duplicate rows (ignoring the row number) | 0 |
| Duplicate titles | 7 |
| Duplicate (Date, Title) pairs | 1 |
| Duplicate article texts | 0 |
| First column has no name (blank header, values 0 to 1,132) | 1 column |
| Date range | 2018-01-01 to 2019-01-18 (319 distinct dates; 1,091 articles in 2018 and 42 in 2019) |
| Dates stored as text with no time of day | 1,133 rows |
| Articles containing line breaks | 1,133 |
| Articles starting with the boilerplate "© Reuters." | 977 |
| Articles containing non-ASCII characters | 1,126 |
| Titles containing non-ASCII characters | 35 |
| Titles starting with "Forex -" (the other 336 do not) | 797 |
| Article length (characters): minimum, median, maximum | 549 / 1,857 / 5,176 |

## 5. Notes for Phase IV (not fixed yet)
- Combine Date and Time into one timestamp and convert text to DATE or TIMESTAMP.
- Round the change columns and prices to a sensible precision.
- Decide whether to keep the derived change columns (BCh, ACh) or calculate them.
- News text exceeds 4,000 characters in some rows and contains line breaks, quotes and non-ASCII characters, so loading needs a large-text column and UTF-8 handling.
- News dates have no time of day, so an article can only be linked to a price date, not to an hour.

