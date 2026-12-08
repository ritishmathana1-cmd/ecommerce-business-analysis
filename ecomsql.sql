CREATE DATABASE ecom_insights;
USE ecom_insights;
-- create the outlines of all the required tables first
CREATE TABLE categories
(
			id INT,
            category_name VARCHAR(255),
            category_description VARCHAR(255),
            average_price NUMERIC(10,2)
);
SELECT * FROM categories;
CREATE TABLE customers
(
			id INT,
            full_name VARCHAR(255),
            email VARCHAR(255),
            registration_date DATE,
            city VARCHAR(255)
);
SELECT * FROM customers;
-- inserted values in the first two tables using import wizard as they dont have blank values 
-- used the LOAD INFILE syntax for the rest as they have blank values in them
CREATE TABLE orders
(			id INT,
			customer_id INT,
            order_date DATE,
            total_amount DOUBLE,
            quantity INT,
            discount_amount DOUBLE
);
SELECT * FROM orders;
LOAD DATA LOCAL INFILE 'C:/SQL/E-commerce Project/ecommerce-orders.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(id, customer_id, @order_date, @total_amount, @quantity, @discount_amount)
SET 
  order_date = NULLIF(@order_date, ''),
  total_amount = NULLIF(@total_amount, ''),
  quantity = NULLIF(@quantity, ''),
  discount_amount = NULLIF(@discount_amount, '');
CREATE TABLE payments
(
			id INT,
            order_id INT,
            payment_method VARCHAR(255),
            payment_date DATETIME,
            transaction_fee NUMERIC(10,2)
);
SELECT * FROM payments;
LOAD DATA LOCAL INFILE 'C:/SQL/E-commerce Project/ecommerce-payments.csv'
INTO TABLE payments 
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(id, order_id, @payment_method, @payment_date, @transaction_fee)
SET
payment_method=NULLIF(@payment_method,''),
payment_date=NULLIF(@payment_date,''),
transaction_fee=NULLIF(@transaction_fee,'')
;
CREATE TABLE products
(
			id INT,
            product_name VARCHAR(255),
            category_id INT,
            price NUMERIC(10,2),
            stock_quantity INT,
            rating INT
);
SELECT * FROM products;
LOAD DATA LOCAL INFILE 'C:/SQL/E-commerce Project/ecommerce-products.csv'
INTO TABLE products
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(id, product_name, category_id, @price, @stock_quantity,  @rating)
SET 
price=NULLIF(@price,''),
stock_quantity=NULLIF(@stock_quantity,''),
rating=NULLIF(@rating,'');
-- checking for all the missing values in each table to handle them during further analysis
SELECT 
	COUNT(*) AS total_records,
    SUM(id IS NULL) AS missing_ids,
    SUM(category_name IS NULL ) AS missing_category_name,
    SUM(category_description IS NULL) AS missing_des,
    SUM(average_price IS NULL) AS missing_price
FROM categories;
SELECT 
	COUNT(*) AS total_records,
    SUM(full_name IS NULL) AS missing_names,
    SUM(email IS NULL) AS missing_emails,
    SUM(registration_date IS NULL) AS missing_dates,
    SUM(city IS NULL) AS missing_city
FROM customers;
SELECT 
	COUNT(*) AS total_records,
    SUM(id IS NULL) AS missing_ids,
    SUM(customer_id IS NULL) AS missing_cid,
    SUM(order_date IS NULL) AS missing_odate,
    SUM(total_amount IS NULL) AS missing_amt,
    SUM(quantity IS NULL) AS missing_qty,
    SUM(discount_amount IS NULL) AS missing_dis
FROM orders;
SELECT
    COUNT(*) AS total_records,
    SUM(id IS NULL) AS missing_ids,
    SUM(order_id IS NULL) AS missing_orders,
    SUM(payment_method IS NULL) AS missing_methods,
    SUM(payment_date IS NULL) AS missing_dates,
    SUM(transaction_fee IS NULL) AS missing_fees
FROM payments;
SELECT 
	COUNT(*) AS total_rec,
    SUM(id IS NULL) AS missing_ids,
    SUM(product_name IS NULL) AS missing_name,
    SUM(category_id IS NULL) AS missing_cid,
    SUM(price IS NULL) AS missing_price,
    SUM(stock_quantity IS NULL) AS missing_stk,
    SUM(rating IS NULL) AS missing_rating
FROM products;
-- validating the relationships across tables
-- orders -> customers
SELECT o.id, o.customer_id
FROM orders o
LEFT JOIN customers c
ON o.customer_id=c.id
WHERE c.id IS NULL;
-- payments -> orders
SELECT p.id, p.order_id
FROM payments p
LEFT JOIN orders o 
ON o.id=p.order_id
WHERE o.id IS NULL;
-- products-> categories
SELECT p.id, p.category_id
FROM products p 
LEFT JOIN categories c 
ON c.id=p.category_id
WHERE c.id IS NULL;
-- taking out some basic business insights
-- 1 order date range 
SELECT 
	MIN(order_date) AS oldest_order_date,
    MAX(order_date)AS latest_order_date
FROM orders;
-- 2 Customer distribution by city
SET SQL_SAFE_UPDATES=0;
UPDATE customers
SET city='unknown'
WHERE city IS NULL
	OR city=''; -- BECAUSE WE HAVE BLANK VALUES IN THE city column
SELECT 
	city,
	COUNT(*) AS customer_count 
FROM customers
GROUP BY city
ORDER BY customer_count DESC;
-- 3 Payment methods distribution
SELECT 
	payment_method,
    COUNT(*) AS customer_count
FROM payments
GROUP BY payment_method
ORDER by customer_count DESC;
-- Sales Performance
-- How much revenue has the e-commerce business generated, and what is its average order value?
/*Total orders:	Number of orders placed
Orders with recorded amounts:	Orders with available revenue data
Missing order amounts:	Orders with unavailable revenue data
Total recorded revenue:	Sum of available order amounts
Average order value:	Average of available order amounts*/
SELECT 
		COUNT(*) AS total_orders_placed,
        COUNT(total_amount) AS total_recorded_amts,
        (COUNT(*)-COUNT(total_amount)) AS missing_amts,
        SUM(total_amount) AS total_recorded_rev,
        AVG(total_amount) AS avg_order_value
FROM orders;
-- Which months  generate the highest revenue, and how does revenue change over time?
-- For 2021
SELECT 
	DATE_FORMAT(order_date, '%Y-%m') as Month_year,
    ROUND(SUM(total_amount),2) AS rev_monthly,
    COUNT(id) AS total_orders,
    COUNT(total_amount) AS total_recorded_orders,
    (COUNT(id)-COUNT(total_amount)) AS missing_orders
FROM orders
WHERE YEAR(order_date)=2021
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY DATE_FORMAT(order_date, '%Y-%m') ASC;
-- for 2022
SELECT 
	DATE_FORMAT(order_date, '%Y-%m') as Month_year,
    ROUND(SUM(total_amount),2) AS rev_monthly,
    COUNT(id) AS total_orders,
    COUNT(total_amount) AS total_recorded_orders,
    (COUNT(id)-COUNT(total_amount)) AS missing_orders
FROM orders
WHERE YEAR(order_date)=2022
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
ORDER BY DATE_FORMAT(order_date, '%Y-%m') ASC;

-- How much did monthly revenue increase or decrease compared with the previous month?
WITH monthly_sales
AS (SELECT
		DATE_FORMAT(order_date, '%Y-%m') AS sales_month,
        ROUND(SUM(total_amount),2) AS monthly_revenue
	FROM orders
    GROUP BY DATE_FORMAT(order_date, '%Y-%m')
    )
SELECT 
	sales_month,
    monthly_revenue,
    LAG(monthly_revenue) OVER( 
    ORDER BY sales_month) AS previous_month_rev,
    ROUND((monthly_revenue-LAG(monthly_revenue) OVER( 
    ORDER BY sales_month)),2) AS rev_diff,
    100*(monthly_revenue-LAG(monthly_revenue) OVER( 
    ORDER BY sales_month))/    LAG(monthly_revenue) OVER( 
    ORDER BY sales_month) AS growth_percentage
    
FROM monthly_sales;
-- How many customers are repeat customers, and how many have placed only one order?
WITH buying_habits AS (
SELECT COUNT(o.customer_ID) AS orders_placed, c.full_name,
CASE 
	WHEN COUNT(o.customer_ID)=1 THEN 'One_time_customer'
    WHEN COUNT(o.customer_ID)>1 THEN 'repeat_customer'
    ELSE 'no_orders'
END AS Buying_habit
FROM customers c 
LEFT JOIN orders o
ON c.id=o.customer_ID
GROUP BY c.full_name,c.id)
SELECT 
 Buying_habit,COUNT(*) AS num_o_custoemrs FROM buying_habits
GROUP BY Buying_habit;
-- Which are the top 10 customers by total spending?
SELECT c.id,c.full_name,
	   ROUND(SUM(o.total_amount),2) AS total_spending,
       COUNT(o.id) as total_orders,
       ROUND(SUM(o.total_amount),2)/ COUNT(o.id) AS avg_order_value
FROM customers c
JOIN orders o
ON c.id=o.customer_ID
GROUP BY c.full_name,c.id
ORDER BY total_spending DESC LIMIT 10;
-- Which customers have spent more than $5,000 in total and placed at least 3 orders?
SELECT 
		c.id,
		c.full_name,
        ROUND(SUM(o.total_amount),2) AS total_spending,
        COUNT(o.id) AS total_orders
FROM customers c
JOIN orders o 
ON c.id=o.customer_ID
GROUP BY c.full_name,c.id
HAVING total_spending>5000 AND total_orders>3
ORDER BY total_spending DESC;

-- What percentage of the company's recorded order revenue does each customer contribute?
WITH customer_rev AS(
SELECT 
		c.id,
        c.full_name,
        c.city,
        SUM(o.total_amount) AS total_spending
FROM customers c
JOIN orders o 
ON c.id=o.customer_ID
GROUP BY c.id,c.full_name,c.city
				    
                    )
SELECT id,
		full_name,
        city,
        ROUND(total_spending,2) AS total_spending,
        ROUND(total_spending*100/
        SUM(total_spending) OVER(),5) AS rev_contri_percentage
FROM customer_rev
ORDER BY total_spending DESC;

-- Publisher's questions 
-- What are the most popular product categories among customers?
UPDATE  categories
SET category_name='unknown'
WHERE category_name IS NULL OR TRIM(category_name)='';
SELECT 
		c.id,c.category_name,AVG(p.rating), COUNT(p.rating)
FROM categories c 
JOIN products p
ON c.id=p.category_ID
GROUP BY c.id, c.category_name
ORDER BY AVG(p.rating) DESC;
-- How do total order amounts vary by payment method?
SELECT 
		p.payment_method,SUM(o.total_amount) AS total_order_amt
FROM orders o 
JOIN payments p 
ON o.id=p.order_ID
GROUP BY p.payment_method
ORDER BY SUM(o.total_amount) DESC;
-- Which customers have the highest lifetime value based on their orders?
SELECT c.id,c.full_name,
	   ROUND(SUM(o.total_amount),2) AS total_spending,
       COUNT(o.id) as total_orders,
       ROUND(SUM(o.total_amount),2)/ COUNT(o.id) AS avg_order_value
FROM customers c
JOIN orders o
ON c.id=o.customer_ID
GROUP BY c.full_name,c.id
ORDER BY total_spending DESC LIMIT 5;
-- What trends can be observed in order quantities over time?
--  2021
SELECT order_date, quantity FROM orders
WHERE YEAR(order_date)=2021 
ORDER BY order_date ASC;
-- 2022
SELECT order_date, quantity FROM orders
WHERE YEAR(order_date)=2022
ORDER BY order_date ASC;
