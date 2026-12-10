# Instacart Data Analysis

**Produce Fills the Cart, Dairy Brings You Back**

Which department drives more value for Instacart, dairy & eggs or produce? We compared the two biggest departments on two measures. The first is customer loyalty, meaning how often items get reordered. The second is basket size, meaning how many items people buy per order.

This project was built for our Data Analysis class at St. Edward's University by Jacqueline Perales, Sofia and Khadeja.

## The data

We used the [Instacart Market Basket Analysis](https://www.kaggle.com/datasets/psparks/instacart-market-basket-analysis) dataset from Kaggle. It covers more than 3 million anonymized grocery orders from over 200,000 Instacart users.

| File | Rows |
|---|---|
| order_products__prior.csv | 32,434,489 |
| order_products__train.csv | 1,384,617 |
| orders.csv | 3,421,083 |
| products.csv | 49,688 |
| aisles.csv | 134 |
| departments.csv | 21 |

Altogether that's **33.8 million items** across **3.3 million orders**.

The raw CSVs are too large for GitHub, so they aren't included here. Download them from Kaggle and place them in a `data/` folder before running the code.

> **Note** The dataset has no prices or store locations, so we measure value by customer behavior (reorders and basket size) and not by revenue.

## What we found

| Measure | Produce | Dairy & Eggs |
|---|---|---|
| Share of all items | 29.2% | 16.7% |
| Reorder rate | 65.0% | **67.0%** |
| Items per order | **3.95** | 2.49 |
| Orders that include it | **74.9%** | 67.7% |

- **Dairy & eggs wins on loyalty, but only slightly.** Its items get reordered a bit more often, and a logistic regression puts the odds of a reorder about 4% higher than produce.
- **Produce wins on basket size.** People put about 4 produce items in an order compared to about 2.5 from dairy & eggs.
- **Together they build the biggest baskets.** Orders with both departments average 13.5 items, compared to about 7 with just one of them and about 4 with neither.
- **Bananas vs. milk.** Bananas are the most ordered product in the dataset (491,291 orders, 84.5% reorder rate). Organic whole milk is almost as loyal (83.1%) but sells about 3.4 times less often.

The short answer is that dairy is the dependable habit and produce is the volume. Instacart gets the most value when shoppers buy both.

## Interactive dashboard

Explore the data yourself on [Tableau Public](PASTE_DASHBOARD_LINK_HERE). You can compare any two departments, filter by day of the week, switch between measures and search for products.

## Files

| File | What it does |
|---|---|
| `instacart_cleaning.R` | Loads the raw Kaggle CSVs, joins orders, products, aisles and departments, and cleans the data for analysis |

## How to run it

1. Install [R](https://www.r-project.org/) and RStudio.
2. Install the packages.
   ```r
   install.packages("tidyverse")
   ```
3. Download the dataset from Kaggle and unzip it into a `data/` folder in this repo.
4. Open `instacart_cleaning.R` and run it.

## Tools

- **R** with tidyverse and ggplot2 for cleaning, analysis and charts
- **Tableau Public** for the interactive dashboard

## Team

- Jacqueline Perales ([GitHub](https://github.com/jperal246))
- Sofia
- Khadeja
