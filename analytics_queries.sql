-- ============================================================
-- Simple WMS Analytics Queries
-- Each one answers a plain business question
-- ============================================================

-- 1. Current stock on hand, per product (across all warehouses)
SELECT
    p.product_name,
    p.category,
    SUM(i.quantity_on_hand) AS total_stock
FROM products p
JOIN inventory i ON p.product_id = i.product_id
GROUP BY p.product_id
ORDER BY total_stock ASC;

-- 2. Products that need to be reordered (stock below reorder point)
SELECT
    p.product_name,
    p.category,
    SUM(i.quantity_on_hand) AS total_stock,
    p.reorder_point
FROM products p
JOIN inventory i ON p.product_id = i.product_id
GROUP BY p.product_id
HAVING total_stock < p.reorder_point
ORDER BY total_stock ASC;

-- 3. Total inventory value (what our current stock is worth, at cost)
SELECT
    ROUND(SUM(i.quantity_on_hand * p.unit_cost), 2) AS total_inventory_value
FROM inventory i
JOIN products p ON i.product_id = p.product_id;

-- 4. Top 10 best-selling products (by quantity shipped)
SELECT
    p.product_name,
    p.category,
    SUM(so.quantity) AS total_quantity_sold
FROM sales_orders so
JOIN products p ON so.product_id = p.product_id
WHERE so.status = 'shipped'
GROUP BY p.product_id
ORDER BY total_quantity_sold DESC
LIMIT 10;

-- 5. Revenue by product category
SELECT
    p.category,
    ROUND(SUM(so.quantity * p.unit_price), 2) AS total_revenue
FROM sales_orders so
JOIN products p ON so.product_id = p.product_id
WHERE so.status = 'shipped'
GROUP BY p.category
ORDER BY total_revenue DESC;

-- 6. Monthly revenue trend
SELECT
    strftime('%Y-%m', so.shipped_date) AS month,
    ROUND(SUM(so.quantity * p.unit_price), 2) AS revenue,
    COUNT(*) AS orders_shipped
FROM sales_orders so
JOIN products p ON so.product_id = p.product_id
WHERE so.status = 'shipped'
GROUP BY month
ORDER BY month;

-- 7. On-time shipment rate (did we ship by the promised date?)
SELECT
    COUNT(*) AS total_shipped,
    SUM(CASE WHEN shipped_date <= promised_date THEN 1 ELSE 0 END) AS on_time,
    ROUND(100.0 * SUM(CASE WHEN shipped_date <= promised_date THEN 1 ELSE 0 END) / COUNT(*), 1) AS on_time_pct
FROM sales_orders
WHERE status = 'shipped';

-- 8. Top 10 customers by total spend
SELECT
    c.customer_name,
    ROUND(SUM(so.quantity * p.unit_price), 2) AS total_spent,
    COUNT(*) AS total_orders
FROM sales_orders so
JOIN customers c ON so.customer_id = c.customer_id
JOIN products p ON so.product_id = p.product_id
WHERE so.status = 'shipped'
GROUP BY c.customer_id
ORDER BY total_spent DESC
LIMIT 10;

-- 9. Supplier reliability — on-time delivery rate
SELECT
    s.supplier_name,
    COUNT(*) AS pos_received,
    SUM(CASE WHEN po.received_date <= po.expected_date THEN 1 ELSE 0 END) AS on_time,
    ROUND(100.0 * SUM(CASE WHEN po.received_date <= po.expected_date THEN 1 ELSE 0 END) / COUNT(*), 1) AS on_time_pct
FROM purchase_orders po
JOIN suppliers s ON po.supplier_id = s.supplier_id
WHERE po.status = 'received'
GROUP BY s.supplier_id
ORDER BY on_time_pct ASC;

-- 10. Stock distribution across warehouses
SELECT
    w.warehouse_name,
    SUM(i.quantity_on_hand) AS total_units_stored,
    ROUND(SUM(i.quantity_on_hand * p.unit_cost), 2) AS inventory_value
FROM inventory i
JOIN warehouses w ON i.warehouse_id = w.warehouse_id
JOIN products p ON i.product_id = p.product_id
GROUP BY w.warehouse_id
ORDER BY inventory_value DESC;
