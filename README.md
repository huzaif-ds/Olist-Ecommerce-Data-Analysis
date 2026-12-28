# Olist E-commerce Data Analysis

## Project overview

This project explores Brazilian e-commerce data to understand sales trends, customer behavior, delivery performance, and product categories. I used Python, PostgreSQL, and Power BI to prepare the data, analyze it, and build an interactive dashboard.

## Tools used

- Python (pandas) for data preparation and exploration
- PostgreSQL for combining tables and calculating business metrics
- Power BI for interactive dashboards and visualizations

## Dashboard

### Revenue Overview

![Revenue Overview](revenue_overview.png)

### Customer Overview

![Customer Overview](customer_overview.png)

## Key findings

- The dashboard shows approximately R$13.22 million in product revenue.
- São Paulo, Rio de Janeiro, and Minas Gerais account for a large share of revenue.
- Orders delivered late have lower average review scores in the dashboard.
- Repeat customers represent a small share of customers in the dashboard.

## Data

The project uses the Olist Brazilian E-commerce Public Dataset, available on [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). Monetary values are in Brazilian reais (R$).

## Running the analysis

1. Download the dataset and extract the CSV files.
2. Use the Python database creation script to load the CSVs into a local PostgreSQL database.
3. Run the SQL analysis queries to create the summary views.
4. Open the Python analysis notebook to explore the results.
5. Open the Power BI report and update its data connection if needed.

Enter your PostgreSQL password when prompted. Keep your credentials out of committed files.
