-- --------------------------------------------------------------
-- 04_return_rate_analysis.sql
-- Project: UK Online Retail Revenue Analysis (PostgreSQL)
-- Purpose: Purpose: return rate by product, order counts behind each rate, NULL handling and coverage checks, and checks on suspicious products.
-- --------------------------------------------------------------

-- ===== Part 1: Return rate by product =====

-- Return rate by product (returned value / sold value), top 10.
-- Excludes quantities beyond +/-999 and products with sales of 1,000 or less
SELECT "Description",
SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END) AS "SoldValue",
-SUM(CASE WHEN "Quantity"<0 THEN "Quantity"*"UnitPrice" END) AS "ReturnedValue",
ROUND(
	100*COALESCE(-SUM(CASE WHEN "Quantity"<0 THEN "Quantity"*"UnitPrice" END),0)/SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END),2
	) AS "ReturnRatePact"
FROM retail_project."OnlineRetailCSV"
WHERE "StockCode"~ '[0-9]'  AND "Quantity" BETWEEN -999 AND 999
GROUP BY "Description"
HAVING SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END)>1000
ORDER BY "ReturnRatePact" DESC
LIMIT 10;

-- How many products pass the sales filter, and how many of them have any returns
SELECT COUNT(*) AS "ProductsResult",
COUNT(*) FILTER(WHERE "ReturnRatePact">0) AS "ProductsWithReturns"
FROM(SELECT "Description",
SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END) AS "SoldValue",
-SUM(CASE WHEN "Quantity"<0 THEN "Quantity"*"UnitPrice" END) AS "ReturnedValue",
ROUND(
	100*COALESCE(-SUM(CASE WHEN "Quantity"<0 THEN "Quantity"*"UnitPrice" END),0)/SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END),2
	) AS "ReturnRatePact"
FROM retail_project."OnlineRetailCSV"
WHERE "StockCode"~ '[0-9]'  AND "Quantity" BETWEEN -999 AND 999
GROUP BY "Description"
HAVING SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END)>1000
ORDER BY "ReturnRatePact" DESC) AS t;

-- Same top 10, with the number of sales orders and return orders behind each return rate
SELECT "Description",
COUNT(DISTINCT CASE WHEN "Quantity">0 THEN "InvoiceNo" END) AS "SoldOrders",
COUNT(DISTINCT CASE WHEN "Quantity"<0 THEN "InvoiceNo" END) AS "ReturnedOrders",
SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END) AS "SoldValue",
-SUM(CASE WHEN "Quantity"<0 THEN "Quantity"*"UnitPrice" END) AS "ReturnedValue",
ROUND(
	100*COALESCE(-SUM(CASE WHEN "Quantity"<0 THEN "Quantity"*"UnitPrice" END),0)/SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END),2
	) AS "ReturnRatePact"
FROM retail_project."OnlineRetailCSV"
WHERE "StockCode"~ '[0-9]'  AND "Quantity" BETWEEN -999 AND 999
GROUP BY "Description"
HAVING SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END)>1000
ORDER BY "ReturnRatePact" DESC
LIMIT 10;

-- Adds order rate (return orders / sales orders) next to the value-based return rate
SELECT 
    "Description", 
    COUNT(DISTINCT CASE WHEN "Quantity" > 0 THEN "InvoiceNo" END) AS "SoldOrders", 
    COUNT(DISTINCT CASE WHEN "Quantity" < 0 THEN "InvoiceNo" END) AS "ReturnedOrders", 
    SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END) AS "SoldValue", 
    -SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END) AS "ReturnedValue", 
    ROUND(
	100*COALESCE(-SUM(CASE WHEN "Quantity"<0 THEN "Quantity"*"UnitPrice" END),0)/SUM(CASE WHEN "Quantity">0 THEN "Quantity"*"UnitPrice" END),2
	)  AS "ReturnRatePact", 
    ROUND(
        100.0 * COALESCE(COUNT(DISTINCT CASE WHEN "Quantity" < 0 THEN "InvoiceNo" END), 0) 
        / COALESCE(COUNT(DISTINCT CASE WHEN "Quantity" > 0 THEN "InvoiceNo" END), 0), 
        2
    ) AS "OrderRate" 
FROM retail_project."OnlineRetailCSV" 
WHERE "StockCode" ~ '[0-9]' 
  AND "Quantity" BETWEEN -999 AND 999 
GROUP BY "Description" 
HAVING SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END) > 1000 
ORDER BY "ReturnRatePact" DESC 
LIMIT 10;

-- ===== Part 2: Checking products with a very high return rate =====

-- Distinct unit prices of the top 10 products by return rate,
-- to check whether a product was sold at more than one price
SELECT DISTINCT "Description", "UnitPrice"
FROM retail_project."OnlineRetailCSV"
WHERE "Description" IN (
    SELECT "Description"
    FROM retail_project."OnlineRetailCSV"
    WHERE "StockCode" ~ '[0-9]' AND "Quantity" BETWEEN -999 AND 999
    GROUP BY "Description"
    HAVING SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END) > 1000
    ORDER BY ROUND(
        100 * COALESCE(-SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END), 0) / 
        SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END), 2
    ) DESC
    LIMIT 10
);

-- Babushka stacking tins: all return rows (quantity -999 to -1)
SELECT "InvoiceNo", "InvoiceDate", "Quantity", "UnitPrice",
       "Quantity" * "UnitPrice" AS "Value"
FROM retail_project."OnlineRetailCSV"
WHERE "Description" = 'SET OF 3 BABUSHKA STACKING TINS'
  AND "Quantity" BETWEEN -999 AND -1
ORDER BY "Quantity";

-- Babushka stacking tins: the 10 largest sale rows (quantity 1 to 999)
SELECT "InvoiceNo", "InvoiceDate", "Quantity", "UnitPrice",
       "Quantity" * "UnitPrice" AS "Value"
FROM retail_project."OnlineRetailCSV"
WHERE "Description" = 'SET OF 3 BABUSHKA STACKING TINS'
  AND "Quantity" BETWEEN 1 AND 999
ORDER BY "Quantity" DESC
LIMIT 10;

-- Babushka stacking tins: the 240-unit sale and credit note, to compare their timestamps
SELECT "InvoiceNo", "InvoiceDate", "Quantity", "UnitPrice",
       "Quantity" * "UnitPrice" AS "Value"
FROM retail_project."OnlineRetailCSV"
WHERE "Description" = 'SET OF 3 BABUSHKA STACKING TINS'
  AND ABS("Quantity") = 240
ORDER BY "InvoiceDate";

-- Babushka stacking tins: return rate after excluding the 240-unit pair
SELECT
	"Description",
	SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END) AS "SoldValue",
	-SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END) AS "ReturnedValue",
	ROUND(
		100.0 * -SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END)
		/ SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END), 2
	) AS "ReturnRatePct"
FROM retail_project."OnlineRetailCSV"
WHERE "Description" = 'SET OF 3 BABUSHKA STACKING TINS'
  AND "StockCode" ~ '[0-9]'
  AND "Quantity" BETWEEN -999 AND 999
  AND ABS("Quantity") <> 240
GROUP BY "Description";

-- ===== Part 3: NULL handling and return-rate coverage =====

-- Return rate for the first 10 products (no ORDER BY, so this is a sample to inspect).
-- NULLIF in the denominator avoids division by zero when sold value is 0.
-- Products with no return rows show NULL, because the numerator is NULL when no row matches the CASE.
SELECT
  "Description",
  ROUND(100.0 * -SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END)
        / NULLIF(SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END), 0), 2) AS "ReturnRatePct"
FROM retail_project."OnlineRetailCSV"
WHERE "StockCode" ~ '[0-9]'
GROUP BY "Description"
LIMIT 10;

-- Same return rate with COALESCE in the numerator, so products with no returns show 0 instead of NULL.
-- NULLIF still protects against a zero denominator (products with no sales cannot get a rate).
SELECT
  "Description",
  ROUND(100.0 * COALESCE(-SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END), 0)
        / NULLIF(SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END), 0), 2) AS "ReturnRatePct"
FROM retail_project."OnlineRetailCSV"
WHERE "StockCode" ~ '[0-9]'
GROUP BY "Description"
ORDER BY "Description"
LIMIT 10;

-- Sold and returned value for every product, with no sales filter.
-- NULL in Sold means the product has no sale rows; NULL in Returned means it has no return rows.
SELECT
"Description",
SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END) AS "Sold",
SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END) AS "Returned"
FROM retail_project."OnlineRetailCSV"
WHERE "StockCode" ~ '[0-9]'
GROUP BY "Description";

-- How many products have no returns, and how many have no sales (or a sold value of zero).
-- Products with no sales cannot get a return rate, because there is nothing to divide by.
SELECT
  COUNT(*) AS "Products",
  COUNT(*) FILTER (WHERE "Returned" IS NULL) AS "ProductsWithNoReturns",
  COUNT(*) FILTER (WHERE "Sold" IS NULL OR "Sold" = 0) AS "ProductsWithNoSales"
FROM (
  SELECT
    "Description",
    SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END) AS "Sold",
    SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END) AS "Returned"
  FROM retail_project."OnlineRetailCSV"
  WHERE "StockCode" ~ '[0-9]'
  GROUP BY "Description"
) AS t;

-- Share of products with at least one return, by sales band (under 100, 100-999, 1000+).
-- COUNT("Returned") skips NULLs, so it counts only products that have returns.
-- NOTE: integer vs decimal division (PostgreSQL). Whole number / whole number drops the decimals (7 / 2 = 3);
-- use 100.0 * a / b for percentages, or ROUND() receives an already-truncated value.
SELECT
  CASE WHEN "Sold" >= 1000 THEN '1000+'
       WHEN "Sold" >= 100  THEN '100-999'
       ELSE 'Under 100' END AS "SalesBand",
  COUNT(*) AS "Products",
  COUNT("Returned") AS "ProductsWithReturns",
  ROUND(100.0 * COUNT("Returned") / COUNT(*), 1) AS "PctWithReturns"
FROM (
  SELECT
    "Description",
    SUM(CASE WHEN "Quantity" > 0 THEN "Quantity" * "UnitPrice" END) AS "Sold",
    SUM(CASE WHEN "Quantity" < 0 THEN "Quantity" * "UnitPrice" END) AS "Returned"
  FROM retail_project."OnlineRetailCSV"
  WHERE "StockCode" ~ '[0-9]'
  GROUP BY "Description"
) AS t
WHERE "Sold" IS NOT NULL
GROUP BY "SalesBand";


-- ===== Part 4: Finding reversal pairs with a self-join =====

-- Self-join: match each large return (r) to a sale (s) of the same product, price and quantity with the sign flipped.
-- Run for one product first (PANTRY CHOPPING BOARD) to check the method before widening it to all products.
SELECT
  r."InvoiceNo" AS "ReturnInvoice", r."InvoiceDate" AS "ReturnDate",
  s."InvoiceNo" AS "SaleInvoice",   s."InvoiceDate" AS "SaleDate",
  r."Quantity" AS "ReturnQty", s."Quantity" AS "SaleQty", r."UnitPrice"
FROM retail_project."OnlineRetailCSV" r
JOIN retail_project."OnlineRetailCSV" s
  ON  s."StockCode" = r."StockCode"
  AND s."Quantity"  = -r."Quantity"
  AND s."UnitPrice" = r."UnitPrice"
WHERE r."Description" = 'PANTRY CHOPPING BOARD'
  AND r."StockCode" ~ '[0-9]'
  AND r."Quantity" <= -100
ORDER BY r."InvoiceDate";

-- Same self-join for SET OF 3 BABUSHKA STACKING TINS: finds the 240-unit pair,
-- where the credit note (13:27) is entered one minute before the sale (13:28).
-- The join does not require the sale to come first, so it catches both orders.
SELECT
  r."InvoiceNo" AS "ReturnInvoice", r."InvoiceDate" AS "ReturnDate",
  s."InvoiceNo" AS "SaleInvoice",   s."InvoiceDate" AS "SaleDate",
  r."Quantity" AS "ReturnQty", s."Quantity" AS "SaleQty", r."UnitPrice"
FROM retail_project."OnlineRetailCSV" r
JOIN retail_project."OnlineRetailCSV" s
  ON  s."StockCode" = r."StockCode"
  AND s."Quantity"  = -r."Quantity"
  AND s."UnitPrice" = r."UnitPrice"
WHERE r."Description" = 'SET OF 3 BABUSHKA STACKING TINS'
  AND r."StockCode" ~ '[0-9]'
  AND r."Quantity" <= -100
ORDER BY r."InvoiceDate";

-- Self-join across all products: each large return (quantity <= -100) matched to every sale of the same
-- product, price and quantity (sign flipped). Rows are candidate matches, not confirmed pairs:
-- one return can match many sales.
SELECT
  r."Description",
  r."InvoiceNo" AS "ReturnInvoice", r."InvoiceDate" AS "ReturnDate",
  s."InvoiceNo" AS "SaleInvoice",   s."InvoiceDate" AS "SaleDate",
  r."Quantity" AS "ReturnQty", s."Quantity" AS "SaleQty", r."UnitPrice"
FROM retail_project."OnlineRetailCSV" r
JOIN retail_project."OnlineRetailCSV" s
  ON  s."StockCode" = r."StockCode"
  AND s."Quantity"  = -r."Quantity"
  AND s."UnitPrice" = r."UnitPrice"
WHERE r."StockCode" ~ '[0-9]'
  AND r."Quantity" <= -100
ORDER BY r."Quantity";

-- How many different return lines (invoice + product) sit behind the joined rows.
-- 1771 joined rows come from 178 return lines, so each return matches about 10 sales on average.
SELECT
  COUNT(*) AS "JoinedRows",
  COUNT(DISTINCT (r."InvoiceNo", r."StockCode")) AS "DistinctReturnLines"
FROM retail_project."OnlineRetailCSV" r
JOIN retail_project."OnlineRetailCSV" s
  ON  s."StockCode" = r."StockCode"
  AND s."Quantity"  = -r."Quantity"
  AND s."UnitPrice" = r."UnitPrice"
WHERE r."StockCode" ~ '[0-9]'
  AND r."Quantity" <= -100;


-- Same self-join, now also requiring the same CustomerID on the sale and the return.
-- Joined rows fall from 1771 to 313 and distinct return lines from 178 to 159;
-- rows with no CustomerID cannot match, so some returns drop out.

SELECT
  COUNT(*) AS "JoinedRows",
  COUNT(DISTINCT (r."InvoiceNo", r."StockCode")) AS "DistinctReturnLines"
FROM retail_project."OnlineRetailCSV" r
JOIN retail_project."OnlineRetailCSV" s
  ON  s."StockCode"  = r."StockCode"
  AND s."Quantity"   = -r."Quantity"
  AND s."UnitPrice"  = r."UnitPrice"
  AND s."CustomerID" = r."CustomerID"
WHERE r."StockCode" ~ '[0-9]'
  AND r."Quantity" <= -100;


-- Check of the three confirmed reversal pairs (chopping board 756 and 186 units, Babushka tins 240 units):
-- in each pair the sale and the return have the same CustomerID.
SELECT "InvoiceNo", "InvoiceDate", "Description", "Quantity", "CustomerID"
FROM retail_project."OnlineRetailCSV"
WHERE "StockCode" ~ '[0-9]'
  AND (
        ("Description" = 'PANTRY CHOPPING BOARD' AND ABS("Quantity") IN (756, 186))
     OR ("Description" = 'SET OF 3 BABUSHKA STACKING TINS' AND ABS("Quantity") = 240)
      )
ORDER BY "Description", "InvoiceDate";
