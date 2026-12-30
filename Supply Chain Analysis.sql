SELECT * FROM supply_chain;

--1. Which Product Categories Generate the Highest Revenue?
SELECT category_name, ROUND(SUM(sales)::NUMERIC,2) AS total_revenue
FROM supply_chain
GROUP BY category_name
ORDER BY total_revenue DESC;

--2. Product categories which generate highest profit.
SELECT category_name, ROUND(SUM(order_profit_per_order)::NUMERIC,2) AS total_profit
FROM supply_chain
GROUP BY category_name
ORDER BY total_profit DESC;

--3. Products that generate high sales but low or negative profit.
WITH product_summary AS (
    SELECT
        product_name,
        SUM(sales) AS total_revenue,
        SUM(order_profit_per_order) AS total_profit
    FROM supply_chain
    GROUP BY product_name
)

SELECT
    product_name,
    ROUND(total_revenue::NUMERIC,2) AS total_revenue,
    ROUND(total_profit::NUMERIC,2) AS total_profit,
    ROUND((total_profit / total_revenue * 100)::NUMERIC,2) AS profit_margin
FROM product_summary
WHERE (total_profit / total_revenue) < 0.05
ORDER BY total_revenue DESC;

--4. Which countries contribute the most revenue and profit?
SELECT order_country, ROUND(SUM(sales)::NUMERIC,2) AS total_revenue,
	   ROUND(SUM(order_profit_per_order)::NUMERIC,2) AS total_profit
FROM supply_chain
GROUP BY order_country
ORDER BY total_revenue DESC;

--5. Which customer segments are the most profitable?
SELECT customer_segment, ROUND(SUM(order_profit_per_order)::NUMERIC,2) AS total_profit
FROM supply_chain
GROUP BY customer_segment;

--6. Which shipping mode has the highest late delivery rate?
SELECT shipping_mode, COUNT(*) AS total_orders,
       COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END) AS late_orders,
       ROUND( COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END) * 100.0 / COUNT(*),2) AS late_delivery_rate
FROM supply_chain
GROUP BY shipping_mode
ORDER BY late_delivery_rate DESC;

--7. Which regions experience the most late delivery rate?
SELECT  order_region, COUNT(*) AS total_orders,
       COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END) AS late_orders,
       ROUND(COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END) * 100.0/ COUNT(*),2) AS late_delivery_rate
FROM supply_chain
GROUP BY 1
ORDER BY late_delivery_rate DESC;

--8. What is the business impact of each delivery status on sales performance?
SELECT delivery_status, COUNT(*) AS total_orders,
	   ROUND(SUM(sales)::NUMERIC,2) AS total_revenue,
       ROUND(AVG(sales)::NUMERIC,2) AS avg_order_value
FROM supply_chain
GROUP BY delivery_status
ORDER BY total_revenue DESC;

--9. Which products are most frequently associated with late deliveries?
SELECT product_name, COUNT(*) AS total_orders,
	   COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END) AS late_deliveries,
	   ROUND(COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END)*100/COUNT(*),2) AS late_deliveries_rate
FROM supply_chain
GROUP BY product_name
ORDER BY late_deliveries_rate DESC;

--10. Which products have the highest discount percentage relative to sales?
SELECT product_name,
       ROUND(SUM(sales)::NUMERIC, 2) AS total_revenue,
       ROUND(SUM(order_item_discount)::NUMERIC, 2) AS total_discount,
       ROUND((SUM(order_item_discount) * 100 / SUM(sales))::NUMERIC, 2) AS discount_percentage
FROM supply_chain
GROUP BY product_name
ORDER BY discount_percentage DESC;

--11. How do different discount levels affect average order value and total sales?
SELECT
    CASE
        WHEN order_item_discount = 0 THEN 'No Discount'
        WHEN order_item_discount <= 20 THEN 'Low Discount'
        WHEN order_item_discount <= 50 THEN 'Medium Discount'
        ELSE 'High Discount'
    END AS discount_category,
    COUNT(*) AS total_orders,
    ROUND(AVG(sales)::NUMERIC, 2) AS avg_sales,
    ROUND(SUM(sales)::NUMERIC, 2) AS total_sales
FROM supply_chain
GROUP BY discount_category
ORDER BY total_sales DESC;

--12. Which customer segments generate above-average profit?
SELECT customer_segment,ROUND(SUM(order_profit_per_order)::NUMERIC,2) AS total_profit
FROM supply_chain
GROUP BY customer_segment
HAVING SUM(order_profit_per_order) > 
(
	SELECT AVG(segment_profit) 
	FROM 
	(
	 	SELECT SUM(order_profit_per_order) AS segment_profit
		 FROM supply_chain
		 GROUP BY customer_segment
	) AS avg_profit
)
ORDER BY total_profit DESC;

--13. Which product categories have a profit margin below the overall company average?
SELECT category_name,
       ROUND(SUM(sales)::NUMERIC, 2) AS total_revenue,
       ROUND(SUM(order_profit_per_order)::NUMERIC, 2) AS total_profit,
       ROUND((SUM(order_profit_per_order) * 100 / SUM(sales))::NUMERIC, 2) AS profit_margin
FROM supply_chain
GROUP BY category_name
HAVING ROUND((SUM(order_profit_per_order) * 100 / SUM(sales))::NUMERIC, 2) <
(
	SELECT ROUND((SUM(order_profit_per_order) * 100 / SUM(sales))::NUMERIC, 2)
	FROM supply_chain
)
ORDER BY profit_margin ;

--14. Which months generate the highest revenue and profit?
SELECT order_month, ROUND(SUM(sales)::NUMERIC,2) AS total_revenue,
	   ROUND(SUM(order_profit_per_order)::NUMERIC,2) AS total_profit
FROM supply_chain
GROUP BY order_month
ORDER BY total_revenue DESC;

--15. Rank the top 3 products by revenue within each product category.
SELECT category_name, product_name, total_revenue
FROM 
(
	SELECT category_name, product_name, ROUND(SUM(sales)::NUMERIC,2) AS total_revenue,
		   RANK() OVER(PARTITION BY category_name ORDER BY SUM(sales) DESC) AS rn
	FROM supply_chain
	GROUP BY 1,2
)
WHERE rn <= 3
ORDER BY category_name, rn;

--16. Which customers contribute to the top 80% of total revenue?
WITH customer_revenue AS
(
    SELECT customer_id, SUM(sales) AS total_revenue
    FROM supply_chain
    GROUP BY customer_id
),

pareto_analysis AS
(
    SELECT customer_id, total_revenue,
           SUM(total_revenue) OVER(ORDER BY total_revenue DESC) AS cumulative_revenue,
           SUM(total_revenue) OVER() AS overall_revenue
    FROM customer_revenue
)

SELECT customer_id, ROUND(total_revenue::NUMERIC,2) AS total_revenue,
       ROUND(cumulative_revenue::NUMERIC,2) AS cumulative_revenue,
       ROUND((cumulative_revenue * 100.0 / overall_revenue)::NUMERIC,2) AS cumulative_percentage
FROM pareto_analysis
WHERE (cumulative_revenue * 100.0 / overall_revenue) <= 80
ORDER BY total_revenue DESC;

--17. Which countries generate high revenue but have below-average profit margins?
SELECT order_country, ROUND(SUM(sales)::NUMERIC,2) AS total_revenue,
       ROUND(SUM(order_profit_per_order)::NUMERIC,2) AS total_profit,
       ROUND((SUM(order_profit_per_order) *100.0 / SUM(sales))::NUMERIC,2) AS profit_margin
FROM supply_chain
GROUP BY order_country
HAVING (SUM(order_profit_per_order) *100.0 / SUM(sales)) <
(
    SELECT AVG(profit_margin)
    FROM
    (
        SELECT SUM(order_profit_per_order) *100.0 / SUM(sales) AS profit_margin
        FROM supply_chain
        GROUP BY order_country
    ) AS country_margin
)
ORDER BY total_revenue DESC;

--18. Which shipping modes generate the highest revenue while maintaining the lowest late-delivery rates?
SELECT shipping_mode, ROUND(SUM(sales)::NUMERIC,2) AS total_revenue,COUNT(*) AS total_orders,
       COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END) AS late_deliveries,
       ROUND(COUNT(CASE WHEN delivery_status = 'Late delivery' THEN 1 END) * 100.0 / COUNT(*),2) AS late_delivery_rate
FROM supply_chain
GROUP BY shipping_mode
ORDER BY total_revenue DESC,late_delivery_rate ASC;

--19. Which customer segments have below-average order values within each market?  
WITH segment_orders AS
(
    SELECT market, customer_segment, ROUND(AVG(sales)::NUMERIC,2) AS avg_order_value
    FROM supply_chain
    GROUP BY market, customer_segment
)

SELECT market,customer_segment,avg_order_value
FROM segment_orders s
WHERE avg_order_value <
(
    SELECT AVG(avg_order_value)
    FROM segment_orders
    WHERE market = s.market
)
ORDER BY market, avg_order_value;

--20. Which months experienced the largest increase or decline in revenue compared to the previous month?
WITH monthly_revenue AS
(
    SELECT EXTRACT(MONTH FROM order_date) AS month_no, order_month, SUM(sales) AS total_revenue
    FROM supply_chain
    GROUP BY month_no,order_month
)

SELECT
    order_month, ROUND(total_revenue::NUMERIC,2) AS total_revenue,
    ROUND(LAG(total_revenue) OVER(ORDER BY month_no)::NUMERIC,2) AS previous_month_revenue,
    ROUND((total_revenue - LAG(total_revenue) OVER(ORDER BY month_no))::NUMERIC,2) AS revenue_change,
    ROUND(((total_revenue - LAG(total_revenue) OVER(ORDER BY month_no)) *100.0 / LAG(total_revenue) OVER(ORDER BY month_no))::NUMERIC,2) AS percentage_change
FROM monthly_revenue
ORDER BY month_no;


WITH monthly_revenue AS
(
    SELECT EXTRACT(MONTH FROM order_date) AS month_no, order_month, ROUND(SUM(sales)::NUMERIC,2) AS total_revenue
    FROM supply_chain
    GROUP BY month_no,order_month
)

SELECT
    order_month, ROUND(total_revenue::NUMERIC,2) AS total_revenue,
    LAG(total_revenue) OVER(ORDER BY month_no) AS previous_month_revenue,
    total_revenue - LAG(total_revenue) OVER(ORDER BY month_no) AS revenue_change,
    ROUND(((total_revenue - LAG(total_revenue) OVER(ORDER BY month_no)) *100.0 / LAG(total_revenue) OVER(ORDER BY month_no))::NUMERIC,2) AS percentage_change
FROM monthly_revenue
ORDER BY month_no;

--21. Which products generate above-average revenue but have the lowest profit margin within each category?
WITH product_summary AS
(
    SELECT category_name, product_name, SUM(sales) AS total_revenue,
           SUM(order_profit_per_order) AS total_profit,
           SUM(order_profit_per_order) * 100.0 / SUM(sales) AS profit_margin
    FROM supply_chain
    GROUP BY category_name, product_name
),

ranked_products AS
(
    SELECT category_name, product_name, ROUND(total_revenue::NUMERIC,2) AS total_revenue,
           ROUND(total_profit::NUMERIC,2) AS total_profit,
           ROUND(profit_margin::NUMERIC,2) AS profit_margin,
           RANK() OVER(PARTITION BY category_name ORDER BY profit_margin) AS profit_rank
    FROM product_summary p
    WHERE total_revenue >
    (
        SELECT AVG(total_revenue)
        FROM product_summary
        WHERE category_name = p.category_name
    )
)

SELECT category_name, product_name, total_revenue,
       total_profit, profit_margin
FROM ranked_products
WHERE profit_rank = 1
ORDER BY total_revenue DESC;

-- 22.Which regions most consistently generated above-average monthly revenue compared to other regions?
WITH monthly_region_revenue AS
(
    SELECT EXTRACT(MONTH FROM order_date) AS month_no, order_month, order_region, SUM(sales) AS total_revenue
    FROM supply_chain
    GROUP BY month_no, order_month, order_region
)

SELECT order_month, order_region, ROUND(total_revenue::NUMERIC,2) AS total_revenue
FROM monthly_region_revenue mr
WHERE total_revenue >
(
    SELECT AVG(total_revenue)
    FROM monthly_region_revenue
    WHERE order_month = mr.order_month
)
ORDER BY month_no, total_revenue DESC;

