# Magnificent Seven market data pipeline design

**AWS architecture and SQL • Kadin Kolstad • Eastern University • December 2026**

I designed a watchlist to answer two questions for a trader. Which of seven stocks moved the most in the last half hour? Which traded the most relative to its usual volume at that time of day?

I documented the proposed AWS architecture, wrote two SQL queries for Amazon Athena and presented a worked example. The project ended at the design stage. I did not deploy the pipeline or run the queries on AWS.

[Design document (PDF)](watchlist-design.pdf) · [SQL queries](watchlist.sql) · [Slides (PDF)](watchlist-slides.pdf) · [Portfolio](https://kadinkolstad.com/#watchlist)

## Why the validation step matters

In the Nvidia example, reporting only the first 15 minutes would turn a decline into an apparent gain. The sample covers December 3, 2026, on IEX. All times are Eastern.

| Interval | Opening price | Closing price | Shares traded |
| --- | ---: | ---: | ---: |
| 2:30–2:45 p.m. | $149.245 | $149.31 | 109,231 |
| 2:45–3:00 p.m. | $149.29 | $148.51 | 129,064 |
| **Full half hour** | **$149.245** | **$148.51** | **238,295** |

Nvidia ended the half hour down **0.4925%**. My design would flag a batch with a missing record and withhold the entire interval from analysis until the data could be corrected.

## Proposed architecture

![EventBridge schedules ingestion. Lambda functions validate and aggregate records across S3 storage zones. Athena handles analysis and SNS delivers alerts.](watchlist-architecture.png)

1. **Collect** two 15-minute bars per stock from the Alpaca Market Data API. An EventBridge schedule would trigger a Lambda function every 30 minutes during market hours.
2. **Validate** all 14 expected observations for correct timestamps, valid prices and positive volume. Reject incomplete or duplicate intervals. Store raw and validated records separately in S3.
3. **Aggregate** each pair into a half-hour summary. Use the opening price of the first bar, the closing price of the second and the sum of their volumes.
4. **Rank** price movements and calculate relative volume with Athena. Separate SNS alerts would cover data quality, processing failures and price moves of at least 2%.

## Reading the SQL

The [two queries](watchlist.sql) use the proposed table in section 7 of the design document. The first ranks absolute percentage changes and labels the direction. The second joins each observation to the same time of day on 20 previous trading dates. A stock needs 20 matching dates to qualify.

The **2.38×** example in the slides divides 238,295 shares by a **hypothetical** average of 100,000. I did not have the full historical series. The IEX sample also covers only one exchange.

## Materials and sources

The portfolio PDF covers sections 1–8 of the academic design. I omitted the appendix containing a raw API response. The slide deck includes the missing-record scenario and a recovery plan.

[Alpaca historical stock bars](https://docs.alpaca.markets/us/reference/stockbars) · [Lambda and S3](https://docs.aws.amazon.com/lambda/latest/dg/with-s3.html) · [Amazon Athena tables](https://docs.aws.amazon.com/athena/latest/ug/create-table.html)
