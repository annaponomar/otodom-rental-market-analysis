WITH deduped_raw AS (
  SELECT *
  FROM `otodom-project-507812.otodom_raw.otodom_raw_1`
  QUALIFY COUNT(*) OVER (PARTITION BY Link) = 1
),
parsed_base AS (
  SELECT
    *,
    REGEXP_EXTRACT(Link, r'-ID([A-Za-z0-9]+)$') AS offer_id,
    SAFE_CAST(
      REGEXP_REPLACE(
        SPLIT(Area, '.')[SAFE_OFFSET(0)],
        r'[^0-9]',
        ''
      ) AS INT64
    ) AS area_num,
    SAFE_CAST(
      REGEXP_REPLACE(
        SPLIT(CAST(Price AS STRING), '.')[SAFE_OFFSET(0)],
        r'[^0-9]',
        ''
      ) AS INT64
    ) AS price_num,
    SAFE_CAST(
      REGEXP_REPLACE(
        SPLIT(Additional_payment, ',')[SAFE_OFFSET(0)],
        r'[^0-9]',
        ''
      ) AS INT64
    ) AS additional_payment_num,
    SAFE_CAST(
      REGEXP_EXTRACT(TRIM(Rooms), r'^(\d+)') AS INT64
    ) AS rooms_num,
    CASE
      WHEN Floor IS NULL THEN NULL
      WHEN LOWER(TRIM(Floor)) = 'suterena' THEN -1
      WHEN LOWER(TRIM(Floor)) = 'parter' THEN 0
      WHEN REGEXP_CONTAINS(TRIM(Floor), r'^([1-9]|10)\s*piętro$')
        THEN SAFE_CAST(REGEXP_EXTRACT(TRIM(Floor), r'^(\d+)') AS INT64)
    END AS floor_num,
    CASE
      WHEN TRIM(announsment_type) IN ('Biuro nieruchomości', 'Developer')
        THEN 'Business'
      WHEN TRIM(announsment_type) = 'Oferta prywatna'
        THEN 'Private'
      ELSE 'Missing'
    END AS announcement_type_clean
  FROM deduped_raw
),
with_total AS (
  SELECT
    *,
    price_num + COALESCE(additional_payment_num, 0) AS total_price
  FROM parsed_base
  WHERE price_num IS NOT NULL
),
area_bounds AS (
  SELECT
    APPROX_QUANTILES(area_num, 100)[OFFSET(1)]  AS p01,
    APPROX_QUANTILES(area_num, 100)[OFFSET(99)] AS p99
  FROM with_total
  WHERE area_num IS NOT NULL
),
total_price_bounds AS (
  SELECT
    APPROX_QUANTILES(total_price, 100)[OFFSET(1)]  AS p01,
    APPROX_QUANTILES(total_price, 100)[OFFSET(99)] AS p99
  FROM with_total
  WHERE total_price IS NOT NULL
),
filtered_data AS (
  SELECT
    d.*
  FROM with_total AS d
  CROSS JOIN area_bounds AS ab
  CROSS JOIN total_price_bounds AS tpb
  WHERE
    d.offer_id IS NOT NULL
    AND d.area_num BETWEEN ab.p01 AND ab.p99
    AND d.total_price BETWEEN tpb.p01 AND tpb.p99
    AND NOT REGEXP_CONTAINS(TRIM(d.Rooms), r'^\d+\s*-\s*\d+')
    AND (
      d.Floor IS NULL
      OR LOWER(TRIM(d.Floor)) IN ('suterena', 'parter')
      OR REGEXP_CONTAINS(TRIM(d.Floor), r'^([1-9]|10)\s*piętro$')
    )
),
items AS (
  SELECT
    f.*,
    TRIM(SPLIT(f.Address, ',')[SAFE_OFFSET(ARRAY_LENGTH(SPLIT(f.Address, ',')) - 1)]) AS p1,
    TRIM(SPLIT(f.Address, ',')[SAFE_OFFSET(ARRAY_LENGTH(SPLIT(f.Address, ',')) - 2)]) AS p2,
    TRIM(SPLIT(f.Address, ',')[SAFE_OFFSET(ARRAY_LENGTH(SPLIT(f.Address, ',')) - 3)]) AS p3
  FROM filtered_data AS f
),
address_parsed AS (
  SELECT
    * EXCEPT (p1, p2, p3),
    IF(ENDS_WITH(LOWER(p1), 'kie'), p1, NULL) AS voivodeship,
    IF(
      ENDS_WITH(LOWER(p1), 'kie') AND ENDS_WITH(LOWER(p2), 'ki'),
      p2,
      NULL
    ) AS powiat,
    CASE
      WHEN ENDS_WITH(LOWER(p1), 'kie') AND ENDS_WITH(LOWER(p2), 'ki') THEN p3
      WHEN ENDS_WITH(LOWER(p1), 'kie') THEN p2
      ELSE p1
    END AS city
  FROM items
)
SELECT DISTINCT
  offer_id,
  voivodeship,
  city,
  area_num,
  total_price,
  rooms_num,
  floor_num,
  announcement_type_clean AS announsment_type
FROM address_parsed;
