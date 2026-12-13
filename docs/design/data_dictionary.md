# Data dictionary (logical design, no data types)

Six tables built from `eurusd_hour.csv` and `eurusd_news.csv` after normalisation to 3NF. Oracle data types and sizes are added in Phase IV.
"Required" means the column must always have a value. "Unique" means no two rows may share the value.

## CURRENCY_PAIR
One traded pair of currencies. The raw file never stores it; it is implied by the file name.

| Column | Meaning | Required | Key / unique |
|---|---|---|---|
| pair_id | Identifier of the currency pair | Yes | Primary key |
| pair_code | Short code of the pair, for example EURUSD | Yes | Unique |
| base_currency | The currency being priced, for example EUR | Yes | |
| quote_currency | The currency the price is expressed in, for example USD | Yes | |

## TIMEFRAME
The length of time one price bar covers. The raw file never stores it; it is implied by the file name.

| Column | Meaning | Required | Key / unique |
|---|---|---|---|
| timeframe_id | Identifier of the timeframe | Yes | Primary key |
| timeframe_code | Short code of the timeframe, for example H1 | Yes | Unique |
| duration_minutes | Length of one bar in minutes, for example 60 | Yes | |

## PRICE_BAR
One bar of prices for one pair over one timeframe. One row for each row of `eurusd_hour.csv` (93,084 bars).

| Column | Meaning | Required | Key / unique |
|---|---|---|---|
| bar_id | Identifier of the bar | Yes | Primary key |
| pair_id | The pair this bar belongs to | Yes | Foreign key to CURRENCY_PAIR |
| timeframe_id | The timeframe of this bar | Yes | Foreign key to TIMEFRAME |
| bar_datetime | Date and hour at which the bar starts (the raw Date and Time combined) | Yes | Unique together with pair_id and timeframe_id |

## BAR_QUOTE
The prices of one bar on one side of the market. Each bar has exactly two quotes, one BID and one ASK (186,168 expected rows).

| Column | Meaning | Required | Key / unique |
|---|---|---|---|
| bar_id | The bar this quote belongs to | Yes | Primary key (part 1) and foreign key to PRICE_BAR |
| side | Side of the market: BID (price at which the market buys) or ASK (price at which the market sells) | Yes | Primary key (part 2) |
| open_price | Price at the start of the hour | Yes | |
| high_price | Highest price during the hour | Yes | |
| low_price | Lowest price during the hour | Yes | |
| close_price | Price at the end of the hour | Yes | |

Rules checked in the raw data (0 violations in 93,084 bars): the ask is never below the bid, the high is never below the low, and the open and close always lie between the low and the high.

## PHOTO_CREDIT
A news agency named in the photo credit line at the start of an article. Two agencies appear in the data: Reuters (977 articles) and Bloomberg (10 articles).

| Column | Meaning | Required | Key / unique |
|---|---|---|---|
| credit_id | Identifier of the photo credit | Yes | Primary key |
| agency_name | Name of the agency | Yes | Unique |

## NEWS_ARTICLE
One news article. One row for each row of `eurusd_news.csv` (1,133 articles).

| Column | Meaning | Required | Key / unique |
|---|---|---|---|
| article_id | Identifier of the article (replaces the unnamed row counter) | Yes | Primary key |
| pair_id | The pair the article is about | Yes | Foreign key to CURRENCY_PAIR |
| credit_id | The photo credit shown on the article | No (146 articles have none) | Foreign key to PHOTO_CREDIT |
| publish_date | Date the article was published (no time of day in the data) | Yes | |
| title | Headline of the article (7 titles are repeated on different days) | Yes | Not unique |
| photo_caption | Text of the photo caption after the agency name (empty when the photo line only names the agency) | No | |
| body_text | The article text | Yes | |

## Relationships, cardinality and optionality

| Relationship | Reading from each side |
|---|---|
| CURRENCY_PAIR to PRICE_BAR | A pair has zero or many bars. A bar belongs to exactly one pair |
| TIMEFRAME to PRICE_BAR | A timeframe has zero or many bars. A bar has exactly one timeframe |
| PRICE_BAR to BAR_QUOTE | A bar has one or many quotes (exactly two: BID and ASK). A quote belongs to exactly one bar |
| CURRENCY_PAIR to NEWS_ARTICLE | A pair has zero or many articles. An article is about exactly one pair |
| PHOTO_CREDIT to NEWS_ARTICLE | A photo credit appears on zero or many articles. An article has zero or one photo credit |

There is no many-to-many relationship in this data, so no junction table is needed.

## Note on the trading tables

The raw data contains no traders, accounts, trades, risk rules or audit records. Those tables, planned in the Phase 0 proposal, are not part of this design until the instructor confirms whether generated tables may be included.

