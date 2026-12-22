# Otodom Rental Market Analysis

## Business Problem & Objective
Raw rental listings on Otodom are a classic pricing trap: duplicates, missing czynsz/utilities, tail-end luxury outliers, and uneven liquidity across cities distort naive averages and PLN/m² comparisons. For property managers, agencies, investors, and market analysts, decisions built on uncleaned portal feeds misprice units and misallocate acquisition budgets.

This end-to-end pipeline (BigQuery SQL → Python → Tableau Public) turns 5,074 raw scraped offers into 4,524 outlier-resistant market benchmarks (medians, segment matrices, and correlation tests) to answer three commercial questions:
- **Pricing & unit economics:** calibrate asking rents and PLN/m² by city, area bucket, room count, and floor tier—without letting luxury tails skew the baseline.
- **Market prioritization:** separate deep, liquid hubs (Warsaw, Kraków, Wrocław) from thin cities where small sample sizes inflate variance.
- **Supply & sourcing strategy:** audit Business vs. Private share and price spreads to spot where agency competition dominates or direct sourcing is scarce.

## Data Collection & Raw Schema
Listings were scraped from **Otodom** using a Chrome browser extension (rather than a custom scraper), exported locally as a flat file, and manually uploaded into Google BigQuery (otodom-project-507812.otodom_raw.otodom_raw_1) — **5,074 raw rows** before cleaning.

*Raw export snapshot (before cleaning): mixed string/numeric formats in prices and area, missing Additional_payment, room ranges, Polish floor labels (suterena, parter, X piętro), and unparsed comma-separated addresses.*

## Data Cleaning & Feature Engineering (BigQuery SQL)

Raw listings (5,074 rows) were cleaned and reshaped in BigQuery into an analytical dataset of 4,524 rows (550 rows removed), covering the following operations:

- Deduplication by listing URL and final row-level deduplication.
- Extraction of numeric values from area, base rent, and additional fees, then summing base rent and missing-fee-imputed additional charges into total monthly rent (which can understate actual monthly costs when extra charges are omitted).
- Removal of extreme area and total rent outliers using 1st- and 99th-percentile bounds computed from the dataset.
- Parsing address strings from the right to separate city, county (powiat), and voivodeship using Polish administrative suffix rules, noting that non-standard addresses are a weak spot of this approach.
- Standardizing room counts (excluding range values), mapping floor labels to a numeric scale (excluding unmatched labels), and grouping announcement types into Business, Private, and Missing.

## Exploratory Analysis & Visualization (Python)

After exporting the cleaned dataset (4,524 rows), analysis and visualization were carried out in Python using Pandas, NumPy, Seaborn, Matplotlib, and SciPy.

- Calculated price per square meter and grouped listings into area brackets, floor bands, and room buckets.
- Built median summary and pivot tables across cities (filtering to cities with more than 30 offers), area ranges, room counts, floor levels, and announcement types, including offer counts and price-per-m² breakdowns.
- Created multi-panel dashboards and correlation charts covering price distributions, top-10 city rankings (median rent, listing volume, and price per m²), announcement-type shares, and bar/heatmap comparisons for the top 5 cities.
- Evaluated relationships between area, room count, floor level, total rent, and price per m² using regression plots, a correlation heatmap, and rank/linear correlation tests with significance values.

## Results & Key Findings

Analysis covers rental asking prices, supply concentration across cities, and pricing sensitivity to size, layout, floor elevation, and seller channel across 4,524 cleaned Otodom listings. Note that missing additional fees were imputed as 0 in total monthly rent, which can slightly understate actual tenant costs where utilities or administrative charges apply off-listing.

### 1. Market Overview & Supply Concentration

<p align="center">
  <img src="images/01_price_distribution.png" alt="Rent price distribution" width="48%"/>
  <img src="images/top%2010%20city%20by%20listing%20.png" alt="Top 10 cities by number of listings" width="48%"/>
</p>

<p align="center">
  <img src="images/Listing%20by%20announcement%20type%20%20.png" alt="Listings by announcement type" width="55%"/>
</p>

- **Price distribution:** Core supply clusters between 1,500 and 5,000 PLN/month (peak around 2,500–3,500 PLN), with an upper tail past 15,000–20,000 PLN driven by large or high-spec units.
- **Volume concentration:** Inventory is heavily concentrated in Warsaw (1,503 offers), followed by Kraków (697), Wrocław (541), Poznań (254), and Gdańsk (201); remaining top-10 markets have thin depth.
- **Channel imbalance:** Business listings dominate the dataset (90.0%), while Private landlords represent 8.8% and Missing labels account for the remaining ~1.2%. Direct-to-owner benchmarks are workable in major hubs (Warszawa: 141, Kraków: 38, Poznań: 37, Wrocław: 27) but unreliable in smaller cities (e.g., Rzeszów and Bydgoszcz: 2 each; Bielsko-Biała: 3; Gdynia: 5).

### 2. Geographic Pricing Tiers

<p align="center">
  <img src="images/top%2010%20median%20price.png" alt="Top 10 cities by median rent" width="85%"/>
</p>
<p align="center">
  <img src="images/top%2010%20price%20m2%20.png" alt="Top 10 cities by median price per m²" width="85%"/>
</p>

- **Warsaw** sits in its own pricing bracket (4,650 PLN/month median; 98 PLN/m²) and should not be blended into national averages for regional decisions.
- **Second tier (Gdańsk, Kraków, Wrocław)** converges on monthly rent (3,450–3,500 PLN), while Gdańsk commands the highest unit rate (82 PLN/m² vs. 79 PLN/m² in Kraków and 78 PLN/m² in Wrocław).
- **Mid-tier markets** (Poznań: 3,142 PLN; Szczecin: 3,246 PLN; Gdynia: 3,300 PLN) trade at slightly lower unit rates (74 PLN/m² in Poznań; 71 PLN/m² in Gdynia and Szczecin).
- **Lower-cost hubs** (Łódź and Katowice around 2,750 PLN/month) show unit medians of 68 PLN/m² (Łódź) and 65 PLN/m² (Katowice, Bydgoszcz). Total rent and rate per m² diverge where typical unit sizes differ.

### 3. Pricing by Layout, Floor & Seller Channel

<p align="center">
  <img src="images/median%20by%20floor,rooms,%20type.png" alt="Median price by floor group, rooms, and announcement type" width="95%"/>
</p>

- **Layout:** Market medians step up from 2,649 PLN (1 room) to 3,400 PLN (2), 4,560 PLN (3), and 6,900 PLN (4+).
- **Floor elevation:** Medians move from 2,370 PLN (basement -1) and 3,180 PLN (ground 0) to 3,490 PLN (1–3), 3,786 PLN (4–6), and 3,825 PLN (7–10), flattening above floors 3–4.
- **Seller channel:** Overall medians for Business and Private listings match at 3,500 PLN, while Missing labels sit lower at 3,215 PLN.

### 4. City-Level Segment Heatmaps (Top 5 Markets)

<p align="center">
  <img src="images/heatmaps.png" alt="Heatmaps comparing top 5 cities by floor group, rooms, and announcement type" width="95%"/>
</p>

- **Room premiums:** Warsaw expands most sharply across room counts (3,200 → 4,200 → 6,150 → 10,125 PLN).
- **Channel divergence:** Despite identical aggregate medians, city-level summary tables (extending beyond the top-5 heatmaps) show splits in both directions: Business listings price higher in Warsaw (4,800 vs. 4,150 PLN), Katowice (2,700 vs. 2,350 PLN), Wrocław (3,470 vs. 3,340 PLN), Gdańsk (3,500 vs. 3,385 PLN), and Bydgoszcz (2,690 vs. 2,625 PLN), whereas Private offers sit higher in Gdynia (4,350 vs. 3,222 PLN), Szczecin (3,600 vs. 3,000 PLN), Łódź (3,150 vs. 2,700 PLN), and Rzeszów (3,334 vs. 2,730 PLN)—likely reflecting layout mix rather than pure broker markups.

### 5. Area, Price per m² & Correlation Analysis

<p align="center">
  <img src="images/correlation.png" alt="Area vs total price, area vs price per m², and Spearman correlation matrix" width="95%"/>
</p>

- **Area vs. total rent:** Strong positive correlation (Pearson r = 0.700, Spearman ρ = 0.636, p < 10⁻¹⁶); room count aligns moderately (Pearson r = 0.542, Spearman ρ = 0.585, p < 10⁻¹⁶).
- **Floor vs. total rent:** Weak but statistically significant lift (Pearson r = 0.141, p = 4.13 × 10⁻²¹; Spearman ρ = 0.167, p = 2.75 × 10⁻²⁹).
- **Area vs. unit rate:** Price per m² declines with apartment size (Pearson r = -0.113, p = 3.19 × 10⁻¹⁴; Spearman ρ = -0.258, p = 6.99 × 10⁻⁷⁰); part of this effect is mechanical because total rent is divided by area.

### Commercial Takeaway
Benchmark Warsaw separately from regional hubs, treat per-m² comparisons as layout-sensitive, and avoid reading channel spreads as causal without controlling for unit size and building attributes.

## Interactive Dashboard (Tableau Public)

At the final stage of the project, the cleaned dataset was published as an interactive **Tableau Public** dashboard combining KPI cards, a Poland map, city rankings, quartiles/box plots, floor-level medians, scatter correlation, and seller-type mix[cite: 10].

> **Live view:** [Poland Rental Market Overview on Tableau Public](https://public.tableau.com/views/OtodomProject/Dashboard1?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)

<p align="center">
  <img src="images/tableu dashboard otodom.png" alt="Poland Rental Market Overview — Tableau Public Dashboard" width="95%"/>
</p>

## Limitations

- Filtering removed 550 of 5,074 raw rows (~10.8%) via deduplication, missing-value rules, 1st/99th percentile trimming, and room/floor parsing, leaving 4,524 listings.
- Zero-imputation of missing extra charges can understate all-in monthly rent.
- Low private-seller share (8.8%) and uneven city/segment counts (e.g., basement units, 4+ rooms) weaken granular comparisons.
- Results reflect asking prices and bivariate relationships without controls for micro-location, age, or fit-out quality.
