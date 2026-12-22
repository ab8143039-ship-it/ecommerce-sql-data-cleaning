/* ============================================================================
   Project: E-Commerce Customer Orders Data Cleaning (20,000 Rows)
   Database: MySQL 8.0+
   Description: Standardizes names, emails, US phone formats, Indian dates 
                (DD-MM-YYYY), product categories, word-to-number quantities, 
                currency prices, and city aliases into a clean analytical view.
   ============================================================================ */

CREATE OR REPLACE VIEW customers_orders_20k.v_clean_customer_orders AS
SELECT
    -- 1. customer_name: trims extra spaces & prevents duplicating single-word names
    CASE
        WHEN LOCATE(' ', REGEXP_REPLACE(TRIM(customer_name), '\\s+', ' ')) = 0
            THEN CONCAT(
                UPPER(LEFT(TRIM(customer_name), 1)),
                LOWER(SUBSTRING(TRIM(customer_name), 2))
            )
        ELSE CONCAT(
            UPPER(LEFT(SUBSTRING_INDEX(REGEXP_REPLACE(TRIM(customer_name), '\\s+', ' '), ' ', 1), 1)),
            LOWER(SUBSTRING(SUBSTRING_INDEX(REGEXP_REPLACE(TRIM(customer_name), '\\s+', ' '), ' ', 1), 2)),
            ' ',
            UPPER(LEFT(SUBSTRING_INDEX(REGEXP_REPLACE(TRIM(customer_name), '\\s+', ' '), ' ', -1), 1)),
            LOWER(SUBSTRING(SUBSTRING_INDEX(REGEXP_REPLACE(TRIM(customer_name), '\\s+', ' '), ' ', -1), 2))
        )
    END AS Customer_name,

    -- 2. email: collapses duplicate '@' signs, lowercases, and converts blanks to NULL
    NULLIF(LOWER(REGEXP_REPLACE(TRIM(email), '@+', '@')), '') AS Email,

    -- 3. phone: strips non-digits cleanly and formats 10- or 11-digit numbers
    CASE
        WHEN phone IS NULL
             OR UPPER(TRIM(phone)) IN ('NULL', 'N/A', 'NONE', '', 'NA')
             OR REGEXP_REPLACE(TRIM(phone), '[^0-9]', '') = ''
            THEN NULL
        WHEN LENGTH(REGEXP_REPLACE(TRIM(phone), '[^0-9]', '')) = 11
             AND LEFT(REGEXP_REPLACE(TRIM(phone), '[^0-9]', ''), 1) = '1'
            THEN CONCAT(
                '(', SUBSTRING(REGEXP_REPLACE(TRIM(phone), '[^0-9]', ''), 2, 3), ') ',
                SUBSTRING(REGEXP_REPLACE(TRIM(phone), '[^0-9]', ''), 5, 3), '-',
                SUBSTRING(REGEXP_REPLACE(TRIM(phone), '[^0-9]', ''), 8, 4)
            )
        WHEN LENGTH(REGEXP_REPLACE(TRIM(phone), '[^0-9]', '')) = 10
            THEN CONCAT(
                '(', SUBSTRING(REGEXP_REPLACE(TRIM(phone), '[^0-9]', ''), 1, 3), ') ',
                SUBSTRING(REGEXP_REPLACE(TRIM(phone), '[^0-9]', ''), 4, 3), '-',
                SUBSTRING(REGEXP_REPLACE(TRIM(phone), '[^0-9]', ''), 7, 4)
            )
        ELSE TRIM(phone)
    END AS Phone,

    -- 4. order_date: parses 6 mixed formats and outputs Indian DD-MM-YYYY format
    DATE_FORMAT(
        CASE
            WHEN TRIM(order_date) REGEXP '^[0-9]{2}-(1[3-9]|2[0-9]|3[01])-[0-9]{4}$'
                THEN STR_TO_DATE(TRIM(order_date), '%m-%d-%Y')
            WHEN TRIM(order_date) REGEXP '^[0-9]{2}-[0-9]{2}-[0-9]{4}$'
                THEN STR_TO_DATE(TRIM(order_date), '%d-%m-%Y')
            WHEN TRIM(order_date) REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                THEN STR_TO_DATE(TRIM(order_date), '%Y-%m-%d')
            WHEN TRIM(order_date) REGEXP '^[0-9]{4}/[0-9]{2}/[0-9]{2}$'
                THEN STR_TO_DATE(TRIM(order_date), '%Y/%m/%d')
            WHEN TRIM(order_date) REGEXP '^[0-9]{2}/(1[3-9]|2[0-9]|3[01])/[0-9]{4}$'
                THEN STR_TO_DATE(TRIM(order_date), '%m/%d/%Y')
            WHEN TRIM(order_date) REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$'
                THEN STR_TO_DATE(TRIM(order_date), '%d/%m/%Y')
            ELSE NULL
        END,
        '%d-%m-%Y'
    ) AS Order_date,

    -- 5. product_category: normalizes whitespace and '&' vs 'and'
    CASE LOWER(TRIM(REGEXP_REPLACE(product_category, '\\s+', ' ')))
        WHEN 'home & kitchen' THEN 'Home & Kitchen'
        WHEN 'home and kitchen' THEN 'Home & Kitchen'
        WHEN 'books' THEN 'Books'
        WHEN 'sports and outdoors' THEN 'Sports & Outdoors'
        WHEN 'sports & outdoors' THEN 'Sports & Outdoors'
        WHEN 'beauty' THEN 'Beauty'
        WHEN 'clothing' THEN 'Clothing'
        WHEN 'electronics' THEN 'Electronics'
        ELSE NULL
    END AS Product_category,

    -- 6. quantity: converts word numbers ('zero'-'ten') and safely casts integers
    CASE LOWER(TRIM(quantity))
        WHEN 'zero' THEN 0
        WHEN 'one' THEN 1
        WHEN 'two' THEN 2
        WHEN 'three' THEN 3
        WHEN 'four' THEN 4
        WHEN 'five' THEN 5
        WHEN 'six' THEN 6
        WHEN 'seven' THEN 7
        WHEN 'eight' THEN 8
        WHEN 'nine' THEN 9
        WHEN 'ten' THEN 10
        ELSE
            CASE
                WHEN TRIM(quantity) REGEXP '^-?[0-9]+$'
                    THEN CAST(TRIM(quantity) AS SIGNED)
                ELSE NULL
            END
    END AS Quantity,

    -- 7. unit_price: strips '$' and 'USD' and casts to numeric DECIMAL(10,2)
    CASE
        WHEN TRIM(REPLACE(REPLACE(UPPER(unit_price), '$', ''), 'USD', '')) REGEXP '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(TRIM(REPLACE(REPLACE(UPPER(unit_price), '$', ''), 'USD', '')) AS DECIMAL(10, 2))
        ELSE NULL
    END AS Unit_price,

    -- 8. city: consolidates city abbreviations and fixes spelling
    CASE LOWER(TRIM(REGEXP_REPLACE(city, '\\s+', ' ')))
        WHEN 'new york' THEN 'New York'
        WHEN 'nyc' THEN 'New York'
        WHEN 'ny' THEN 'New York'
        WHEN 'chicago' THEN 'Chicago'
        WHEN 'san francisco' THEN 'San Francisco'
        WHEN 'sf' THEN 'San Francisco'
        WHEN 'phoenix' THEN 'Phoenix'
        WHEN 'phx' THEN 'Phoenix'
        WHEN 'la' THEN 'Los Angeles'
        WHEN 'los angeles' THEN 'Los Angeles'
        WHEN 'houston' THEN 'Houston'
        ELSE NULLIF(TRIM(city), '')
    END AS City,

    -- 9. status: standardizes to Title Case
    CASE
        WHEN TRIM(`status`) IS NULL OR TRIM(`status`) = '' THEN NULL
        ELSE CONCAT(
            UPPER(LEFT(TRIM(`status`), 1)),
            LOWER(SUBSTRING(TRIM(`status`), 2))
        )
    END AS `Status`

FROM customers_orders_20k.raw_customer_orders_20k;

