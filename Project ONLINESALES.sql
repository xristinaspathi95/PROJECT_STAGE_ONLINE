/* =====================================================================
   PROJECT E-COMMERCE - PROJECT COMPLETED (IN THE CORRECT ORDER)
   Same queries as before, only the order changed:
   1. Create the staging table + load the raw data (SSIS)  2. Find the dirty data
   3. Clean the data (clean table + stored procedure)  4. Insights: MIN / MAX and questions
   ===================================================================== */


/* =====================================================================
   PART 1 - CREATE THE STAGING TABLE AND LOAD THE RAW DATA (SSIS)
   ===================================================================== */

---RAW DATA ARE LOADED AS NVARCHAR SO THE IMPORT DOES NOT FAIL ON BAD VALUES.
CREATE TABLE Stg_OnlineRetail (
    InvoiceNo NVARCHAR(50),
    StockCode NVARCHAR(50),
    Description NVARCHAR(500),
    Quantity NVARCHAR(50),       
    InvoiceDate NVARCHAR(50),    
    UnitPrice NVARCHAR(50),      
    CustomerID NVARCHAR(50),
    Country NVARCHAR(100)
);
GO


---LOAD THE RAW DATA WITH SSIS
---We assume the raw CSV is already loaded into Stg_OnlineRetail with an SSIS package:
---  [ data.csv ] -> Flat File Source -> OLE DB Destination -> [ Stg_OnlineRetail ]
---Every time we have new data, we run the SSIS package again and then the stored procedure (Part 3).


/* =====================================================================
   PART 2 - DATA EXPLORATION: FIND THE DIRTY DATA
   ===================================================================== */

 ---Exercise 1 — Initial Data Exploration
---Write SQL queries to display:

---The first 20 records.
SELECT TOP 20 * FROM SALES


---Exercise 2 — InvoiceNo Investigation
---Write SQL queries to:


---Find all NULL invoice numbers.(NO NULL)
SELECT INVOICENO FROM SALESCLEAN
WHERE InVoiceNo IS NULL



---Find empty or whitespace-only invoice numbers.(DE KSERW AN EINAI KATI LATHOS DEN EXW WHITESPACE)
SELECT * FROM SALESCLEAN
WHERE INVOICENO = '%%'



---Identify invoice numbers containing leading or trailing spaces.(CLAUDE)
SELECT INVOICENO FROM SALESCLEAN
WHERE INVOICENO LIKE ' %' OR INVOICENO LIKE '% '






---Find invoice numbers beginning with C.
SELECT INVOICENO FROM SALESCLEAN
WHERE INVOICENO LIKE 'C%'


---Identify NULL and empty StockCode values.
SELECT * FROM SALESCLEAN
WHERE STOCKCODE IS NULL OR STOCKCODE =''


---Find stock codes containing spaces at the beginning or end.
SELECT STOCKCODE FROM SALESCLEAN
WHERE STOCKCODE LIKE ' %' OR STOCKCODE LIKE '% '


---Investigate whether every stock code represents a product.
----THA TO DOUME MAZI


----Exercise 4 — Description Investigation
---Write SQL queries to:



---Find empty strings.
SELECT DESCRIPTION FROM SALESCLEAN
WHERE DESCRIPTION = ''




---Identify descriptions containing leading or trailing spaces.
SELECT DESCRIPTION FROM SALESCLEAN
WHERE DESCRIPTION LIKE '% ' OR DESCRIPTION LIKE ' %'


---Find StockCodes associated with multiple descriptions.(KOLLHSA)                        ---(GIA KATHE KWDIKO PSAXNOUME PERIGRAFH(GROUP BY STOCKCODE)
SELECT COUNT(DISTINCT DESCRIPTION) AS DISTINCT_DESCRIPTIONS, STOCKCODE FROM SALESCLEAN    --POSES DIAFORETIKES PERIGRAFES COUNT(DISTINCT DESCRIPTION)
GROUP BY STOCKCODE                                                                        --ESTW POLLES>1)
HAVING COUNT(DISTINCT DESCRIPTION)>1
ORDER BY DISTINCT_DESCRIPTIONS DESC




---Find descriptions associated with multiple StockCodes.                           ---(TO IDIO ME PANW ANTISTROFA)
SELECT COUNT(DISTINCT STOCKCODE) AS DISTINCT_STOCKCODE, DESCRIPTION FROM SALESCLEAN
GROUP BY DESCRIPTION
HAVING COUNT(DISTINCT STOCKCODE)>1
ORDER BY DISTINCT_STOCKCODE DESC


---Investigate whether different descriptions for the same StockCode represent inconsistencies. ---(AYTA OXI MONH MOY)


---Identify missing descriptions.
SELECT * FROM SALESCLEAN
WHERE DESCRIPTION IS NULL OR DESCRIPTION = ''

---Find descriptions containing extra spaces. ( DE TO HKSERA)
SELECT '[' +DESCRIPTION + ']' AS DESCRIPTION_VISIBLE --- VRISKEI KENA STHN ARXH H STO TELOS
FROM SALESCLEAN                                        
WHERE DATALENGTH(DESCRIPTION) <> DATALENGTH(TRIM(DESCRIPTION)) --- VRISKEI KENA STH MESH
 OR DESCRIPTION LIKE '% %'                           ---OI AGKYLES STO SELECT DEIXNOUN POY VRISKONTAI TA KENA


---Find NULL quantities.
SELECT QUANTITY FROM SALESCLEAN
WHERE QUANTITY IS NULL

---Find zero quantities.
SELECT QUANTITY FROM SALESCLEAN
WHERE QUANTITY = 0

---Find negative quantities. ---( TA ARNHTIKA EPEIDH EINAI POLLA, EINAI EPISTROFES?)
SELECT QUANTITY FROM SALESCLEAN
WHERE QUANTITY <0

---Identify values that cannot be converted to INT.
--AS TO KANOUME MAZI GIATI MOU DEIXNEI POLLA POU DE KSERW-


---Investigate the relationship between negative quantities and cancellation invoices. 
SELECT * FROM SALESCLEAN
WHERE QUANTITY<1
---PROSPATHW NA VRW ME TO MATI AN TA ARNHTIKA QUANTITIES EXOUN KAPOIO KOINO XARAKTHRISTIKO(TYPOU AN TO INVOICE KSEKINAEI APO C) ALLA
---DE VLEPW KATI KAI PROTIMW NA TO DOUME MAZI


---Exercise 6 — InvoiceDate Investigation
---Write SQL queries to:

---Identify NULL InvoiceDate values.
SELECT * FROM SALESCLEAN
WHERE INVOICEDATE IS NULL


---Find dates that cannot be converted to DATETIME. (EKSHGHSE TO MOU)
SELECT INVOICEDATE, COUNT(*) AS NUM_ROWS
FROM SALESCLEAN
WHERE TRY_CAST(INVOICEDATE AS DATETIME) IS NULL    
AND INVOICEDATE IS NOT NULL                         
GROUP BY INVOICEDATE


---Investigate whether any dates are in the future.(YPARXEI TROPOS NA PROSARMOZETAI GIA KATHE MERA POU PERNAEI SA TO SUBQUERY?)
SELECT * FROM SALESCLEAN
WHERE INVOICEDATE > '2026.11.10'



---Determine whether the date column has a consistent format. (MAZI)


---Exercise 7 — UnitPrice Investigation
---Write SQL queries to:

---Find NULL prices.
SELECT UNITPRICE FROM SALESCLEAN
WHERE UNITPRICE IS NULL

---Identify zero and negative prices.
SELECT UNITPRICE FROM SALESCLEAN
WHERE UNITPRICE = 0 OR UNITPRICE < 0

---Identify prices that cannot be converted to DECIMAL. ( TO TRY CAST TO KATALAVAINW ME TO NULL MPERDEYOMAI)
SELECT * FROM SALESCLEAN
WHERE TRY_CAST(UNITPRICE AS DECIMAL(10,2)) IS NULL
AND UNITPRICE IS NOT NULL

SELECT * FROM SALESCLEAN
WHERE CUSTOMER_ID IS NULL


---Find missing countries.
SELECT * FROM SALESCLEAN
WHERE COUNTRY IS NULL OR COUNTRY= ''

---Identify country names with leading or trailing spaces.
SELECT * FROM SALESCLEAN
WHERE COUNTRY LIKE '% ' OR COUNTRY LIKE ' %'


---Identify potential spelling or naming inconsistencies. (MAZI)


/* =====================================================================
   PART 3 - CLEAN THE DATA: CLEAN TABLE + STORED PROCEDURE
   ===================================================================== */

CREATE TABLE Fact_OnlineSales (
    InvoiceNo NVARCHAR(50),
    StockCode NVARCHAR(50),
    Description NVARCHAR(500),
    Quantity INT,
    InvoiceDate DATETIME,
    UnitPrice DECIMAL(18, 2),
    CustomerID INT,
    Country NVARCHAR(100)
     
)
GO


USE [ON_LINE_RETAIL]
GO
/****** Object:  StoredProcedure [dbo].[CUSTOMER_CLEAN]    Script Date: 17/11/2026 5:44:45 μμ ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
ALTER PROCEDURE [dbo].[CUSTOMER_CLEAN]
AS BEGIN
 TRUNCATE TABLE FACT_ONLINESALES        ---EMPTIES THE TABLE FOR AVOIDING THE DUPLICATES
 INSERT INTO FACT_ONLINESALES 
   (INVOICENO, STOCKCODE, DESCRIPTION, QUANTITY,INVOICEDATE,UNITPRICE, CUSTOMERID, COUNTRY)
   SELECT
   INVOICENO, STOCKCODE, DESCRIPTION,
   TRY_CONVERT(INT, QUANTITY),
   TRY_CONVERT(DATETIME, INVOICEDATE),
   TRY_CONVERT(DECIMAL(18,2),UNITPRICE),
   TRY_CONVERT(INT,
   CASE 
     WHEN CUSTOMERID=' ' THEN -1
     WHEN CUSTOMERID LIKE '%.%' THEN -1
     WHEN CUSTOMERID LIKE '%/%' THEN -1
     ELSE CUSTOMERID
   END),
   CASE
     WHEN COUNTRY=' ' THEN 'NO COUNTRY'
     ELSE COUNTRY
   END
FROM STG_ONLINERETAIL
WHERE   try_convert(int, Quantity) >0 AND
TRY_CONVERT(INT, UnitPrice) > 0 AND CUSTOMERID IS NOT NULL







UPDATE Fact_OnlineSales
SET TOTALPRICE=  (UNITPRICE*QUANTITY), 
    SALETYPE = CASE 
    WHEN QUANTITY >50 THEN 'BULK SALE'
    ELSE 'STANDART SALE'
    END ,
    DAYOFWEEK =DATENAME(WEEKDAY, InvoiceDate),
    ISWEEKEND= case when DATENAME(WEEKDAY, InvoiceDate) in ('Saturday','Sunday') then 1 else 0 end,
    YEARMONTH= FORMAT(InvoiceDate, 'yyyy-MM') ,
    REVENUETIER=CASE
    WHEN (UNITPRICE*QUANTITY) >90 THEN 'HIGH'
    WHEN (UNITPRICE*QUANTITY)   BETWEEN 10 AND 89 THEN 'MEDIUM'
    ELSE 'LOW'
  
  
  END






END


/* =====================================================================
   PART 4 - INSIGHTS: MIN / MAX, COUNTS AND QUESTIONS
   ===================================================================== */

---The 10 most frequent invoice numbers.
SELECT TOP 10 INVOICENO, COUNT(*) AS LINES FROM SALESCLEAN 
GROUP BY INVOICENO
ORDER BY LINES DESC



---The 10 most frequent stock codes.
SELECT TOP 10 STOCKCODE, COUNT(*) AS LINES FROM SALESCLEAN
GROUP BY STOCKCODE
ORDER BY LINES DESC



---The distinct countries.
SELECT DISTINCT(COUNTRY) FROM SALESCLEAN


---Count the number of distinct stock codes.
SELECT DISTINCT COUNT(STOCKCODE) FROM SALESCLEAN



---Identify stock codes that appear unusually frequently.
SELECT COUNT(STOCKCODE) FROM SALESCLEAN
GROUP BY STOCKCODE
ORDER BY COUNT(STOCKCODE) DESC


---Count the number of distinct descriptions.
SELECT  COUNT (DISTINCT DESCRIPTION) FROM SALESCLEAN


---Count distinct descriptions.
SELECT COUNT(DISTINCT DESCRIPTION) FROM SALESCLEAN


---Find the minimum and maximum quantity.
SELECT MAX(QUANTITY) AS MAXIMUM_QUANTITY, MIN(QUANTITY) AS MINIMUN_QUANTITY FROM SALESCLEAN


---Find the earliest and latest invoice dates.
SELECT MAX(INVOICEDATE), MIN(INVOICEDATE) FROM SALESCLEAN


---Count distinct customers.
SELECT COUNT(DISTINCT CUSTOMER_ID) AS DISTINCT_CUSTOMERS FROM SALESCLEAN

---Investigate the number of sales records without a CustomerID.
---(EGW KATALAVA POSES PWLHSEIS EXOUN GINEI SE NULL CUSTOMERID ESY MALLON THES KATI ALLO)
SELECT SUM(UNITPRICE) AS NUMBER_OF_SALES FROM SALESCLEAN
WHERE CUSTOMER_ID IS NULL


---List distinct country values.
SELECT COUNT(DISTINCT COUNTRY) FROM SALESCLEAN

---Count transactions by country.(EPIASA TO KATHE INVOICE NO GIA TRANSACTION)
SELECT * FROM SALESCLEAN
SELECT COUNT(DISTINCT INVOICENO),COUNTRY FROM SALESCLEAN
GROUP BY COUNTRY
