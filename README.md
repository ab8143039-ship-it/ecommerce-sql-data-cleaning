E-Commerce Customer Orders: End-to-End SQL Data Cleaning (20,000 Rows)


Project Overview

Raw transactional data frequently contains inconsistent date formats, text-based numbers, duplicate aliases, and mixed currency symbols that distort business reporting. In this project, I audited, cleaned, and standardized 20,000 raw e-commerce order records in MySQL 8.0+, transforming messy inputs into a structured, analysis-ready SQL view (v_clean_customer_orders).

Repository Structure

• 01_data_cleaning.sql: End-to-end SQL cleaning pipeline using REGEXP, CASE logic, type casting, and STR_TO_DATE wrapped into a reusable SQL VIEW.

Data Cleaning & Edge Cases Handled


Column	Raw Data Issues Identified	SQL Transformation Applied
Customer_name
	Leading/trailing whitespace, inconsistent casing, and single-word names duplicating when split.	Normalized whitespace with REGEXP_REPLACE, applied Title Case, and added a LOCATE(' ', ...) check to prevent single-word duplication.
Email
	Duplicate @ symbols (user@@domain.com), mixed casing, and empty strings.	Collapsed multiple @ signs via regex, standardized to lowercase, and converted blanks to NULL.
Phone
	Mixed separators, country codes (+1), and placeholder strings (N/A, NULL, NONE).	Stripped non-numeric characters cleanly and standardized valid 10- and 11-digit numbers into (XXX) XXX-XXXX format.
Order_date
	6 conflicting string formats (MM-DD-YYYY, DD-MM-YYYY, YYYY-MM-DD, YYYY/MM/DD, MM/DD/YYYY, DD/MM/YYYY).	Validated patterns with regex anchors (^...$), parsed via STR_TO_DATE, and formatted output to DD-MM-YYYY.
Product_category
	Inconsistent spacing and & vs. and variations (Home and Kitchen vs. Home & Kitchen).	Normalized spacing and mapped variants into 6 standardized categories.
Quantity
	Numbers stored as English words ('one' through 'ten') alongside numeric strings.	Converted text numbers to integers and added a numeric regex guard before casting to SIGNED.
Unit_price
	Currency symbols ($) and text labels (USD) preventing aggregation.	Stripped currency text and cast valid values to DECIMAL(10, 2) for accurate financial math.
City
	Abbreviations (NYC, NY, SF, PHX, LA) and misspellings (Houstan).	Consolidated aliases and corrected spelling into standardized city names.
Status
	Inconsistent capitalization (completed, CANCELLED, Pending).	Standardized all order statuses to clean Title Case.

Data Cleaning & Edge Cases HandledExport to Sheets

Next Steps (In Progress)

• Phase 2 – KPI & Revenue Analysis: Querying v_clean_customer_orders to calculate net realized revenue, cancellation leakage, and category performance.
