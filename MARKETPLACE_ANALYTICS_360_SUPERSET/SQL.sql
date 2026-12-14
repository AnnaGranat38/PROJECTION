--ОСНОВНОЙ ДАТАСЕТ(стр.1, )
WITH total_products AS (
    SELECT COUNT(*) AS ttl FROM products
)
SELECT
    o.created_at AS order_date,
    o.user_id AS user_id,
    o.id AS order_id,
    o.status AS order_status,
    o.total_amount AS order_amount,
    oi.quantity AS quantity,
    oi.price AS price,
    oi.quantity * oi.price AS item_total,
    oi.product_id AS product_id,
    tp.ttl AS products_ttl,          
    p."name" AS product_name,
    p.category_id AS category_id,
    c.name AS category_name,
    p.seller_id AS seller_id,
    s.store_name AS seller_name
FROM orders AS o
JOIN orderitems AS oi ON oi.order_id = o.id
JOIN products AS p ON p.id = oi.product_id
JOIN categories AS c ON c.id = p.category_id
JOIN sellers AS s ON s.id = p.seller_id
CROSS JOIN total_products tp
WHERE o.status = 'delivered';

--ПОДРЗРИТЕЛЬНЫЕ СЕЛЛЕРЫ (стр.2)
WITH q1 AS (
    WITH daily AS (
        SELECT
            s.user_id AS "ID",
            s.store_name AS "НАЗВАНИЕ МАГАЗИНА",
            DATE(o.created_at) AS "ДАТА",
            COUNT(DISTINCT o.id) AS "ЗАКАЗОВ СЕГОДНЯ"
        FROM orders o
        JOIN orderitems oi ON oi.order_id = o.id
        JOIN products p ON p.id = oi.product_id
        JOIN sellers s ON s.id = p.seller_id
        WHERE o.status = 'delivered'
        GROUP BY s.user_id, s.store_name, DATE(o.created_at)
    ),
    with_lag AS (
        SELECT
            "ДАТА", "ID", "НАЗВАНИЕ МАГАЗИНА", "ЗАКАЗОВ СЕГОДНЯ",
            LAG("ЗАКАЗОВ СЕГОДНЯ") OVER (PARTITION BY "ID" ORDER BY "ДАТА") AS "ЗАКАЗОВ ВЧЕРА"
        FROM daily
    ),
    rated AS (
        SELECT
            "ДАТА", "ID", "НАЗВАНИЕ МАГАЗИНА", "ЗАКАЗОВ СЕГОДНЯ", "ЗАКАЗОВ ВЧЕРА",
            CASE WHEN "ЗАКАЗОВ ВЧЕРА" > 0 THEN ROUND("ЗАКАЗОВ СЕГОДНЯ"::numeric / "ЗАКАЗОВ ВЧЕРА", 2) ELSE NULL END AS "КОЭФФИЦИЕНТ"
        FROM with_lag
    )
    SELECT "ДАТА", "ID", "НАЗВАНИЕ МАГАЗИНА", "ЗАКАЗОВ СЕГОДНЯ", "ЗАКАЗОВ ВЧЕРА", "КОЭФФИЦИЕНТ"
    FROM rated
    WHERE "КОЭФФИЦИЕНТ" >= 2
),
q2 AS (
    WITH daily AS (
        SELECT
            s.store_name AS "НАЗВАНИЕ МАГАЗИНА",
            s.user_id AS "ID",
            a.street, a.city, a.state, a.country,
            DATE(o.created_at) AS dt,
            COUNT(o.id) AS "Кол-во заказов"
        FROM Orders o
        JOIN OrderItems oi ON oi.order_id = o.id
        JOIN Products p ON p.id = oi.product_id
        JOIN Sellers s ON p.seller_id = s.id
        JOIN Addresses a ON s.user_id = a.user_id
        GROUP BY s.store_name, s.user_id, a.street, a.city, a.state, a.country, DATE(o.created_at)
    ),
    with_lag AS (
        SELECT
            "НАЗВАНИЕ МАГАЗИНА", "ID", dt AS "ДАТА",
            street, city, state, country, "Кол-во заказов",
            LAG("Кол-во заказов") OVER (
                PARTITION BY "НАЗВАНИЕ МАГАЗИНА", "ID", street, city, state, country
                ORDER BY dt
            ) AS "Кол-во заказов вчера"
        FROM daily
    ),
    rated AS (
        SELECT
            CONCAT(country, ', ', state, ', ', city, ', ', street) AS "Адрес",
            "НАЗВАНИЕ МАГАЗИНА", "ID", "ДАТА", "Кол-во заказов", "Кол-во заказов вчера",
            CASE WHEN "Кол-во заказов вчера" > 0 THEN ROUND("Кол-во заказов"::numeric / "Кол-во заказов вчера", 2) ELSE NULL END AS "Коэффициент"
        FROM with_lag
    )
    SELECT "ДАТА", "ID", "НАЗВАНИЕ МАГАЗИНА", "Адрес", "Кол-во заказов", "Кол-во заказов вчера", "Коэффициент"
    FROM rated
    WHERE "Коэффициент" >= 2
),
q3 AS (
  SELECT * FROM (
    SELECT 
      p.seller_id AS "ID",
      s.store_name AS "НАЗВАНИЕ МАГАЗИНА",
      p.id AS "ID ПРОДУКТА",
      p.name AS product_name,
      MIN(oi.price::numeric) AS "МИНИМАЛЬНАЯ ЦЕНА",
      MAX(oi.price::numeric) AS "МАКСИМАЛЬНАЯ ЦЕНА",
      ROUND(MAX(oi.price::numeric)::numeric / NULLIF(MIN(oi.price::numeric), 0), 2) AS "КОЭФФИЦИЕНТ УВЕЛИЧЕНИЯ ЦЕНЫ"
    FROM OrderItems oi
    JOIN Products p ON oi.product_id = p.id
    JOIN Sellers s ON p.seller_id = s.id
    GROUP BY p.seller_id, s.store_name, p.id, p.name
  ) t
  WHERE "КОЭФФИЦИЕНТ УВЕЛИЧЕНИЯ ЦЕНЫ" >= 5
),
list AS (
    SELECT "ID", "НАЗВАНИЕ МАГАЗИНА" FROM q1
    UNION
    SELECT "ID", "НАЗВАНИЕ МАГАЗИНА" FROM q2
    UNION
    SELECT "ID", "НАЗВАНИЕ МАГАЗИНА" FROM q3
),
orders_detail AS (
    SELECT
        o.id AS "order_id",
        o.created_at AS order_date,
        DATE(o.created_at) AS "ДАТА",          
        o.total_amount AS "total_amount",
        o.status AS "status",
        p.seller_id AS "seller_id",          
        p.seller_id AS "ID ПРОДАВЦА",          
        s.user_id AS "user_id",
        s.store_name AS "НАЗВАНИЕ МАГАЗИНА",
        s.store_name AS seller_name,
        a.street AS "УЛИЦА",
        a.city AS "ГОРОД",
        a.state AS "ШТАТ",
        a.country AS "СТРАНА",
        oi.product_id AS "product_id",
        oi.price AS "Цена позиции"
    FROM orders o
    JOIN orderitems oi ON oi.order_id = o.id
    JOIN products p ON p.id = oi.product_id
    JOIN sellers s ON s.id = p.seller_id
    JOIN Addresses a ON a.user_id = s.user_id
    JOIN list ON list."ID" = s.user_id
    WHERE o.status = 'delivered'
)
SELECT * FROM orders_detail
ORDER BY "user_id", order_date

--Селлеры с числом заказов, выросшим в 2 и более раз (стр.2)
WITH daily AS (
    SELECT
        p.seller_id AS "ID",
        s.store_name AS "НАЗВАНИЕ МАГАЗИНА",
        DATE(o.created_at) AS "ДАТА",
        COUNT(DISTINCT o.id) AS "ЗАКАЗОВ СЕГОДНЯ"
    FROM orders o
    JOIN orderitems oi ON oi.order_id = o.id
    JOIN products p ON p.id = oi.product_id
    JOIN sellers s ON s.id = p.seller_id
    WHERE o.status = 'delivered'
    GROUP BY p.seller_id, s.store_name, DATE(o.created_at)
),
with_lag AS (
    SELECT
        "ДАТА",
        "ID",
        "НАЗВАНИЕ МАГАЗИНА",
        "ЗАКАЗОВ СЕГОДНЯ",
        LAG("ЗАКАЗОВ СЕГОДНЯ") OVER (PARTITION BY "ID" ORDER BY "ДАТА") AS "ЗАКАЗОВ ВЧЕРА"
    FROM daily
),
rated AS (
    SELECT
        "ДАТА",
        "ID",
        "НАЗВАНИЕ МАГАЗИНА",
        "ЗАКАЗОВ СЕГОДНЯ",
        "ЗАКАЗОВ ВЧЕРА",
        CASE
            WHEN "ЗАКАЗОВ ВЧЕРА" > 0 THEN ROUND("ЗАКАЗОВ СЕГОДНЯ"::numeric / "ЗАКАЗОВ ВЧЕРА", 2)
            ELSE NULL
        END AS "КОЭФФИЦИЕНТ"
    FROM with_lag
)
SELECT "ДАТА", "ID", "НАЗВАНИЕ МАГАЗИНА", "ЗАКАЗОВ СЕГОДНЯ", "ЗАКАЗОВ ВЧЕРА", "КОЭФФИЦИЕНТ"
FROM rated
WHERE "КОЭФФИЦИЕНТ" >= 2
ORDER BY "КОЭФФИЦИЕНТ" DESC, "ДАТА";
 
--Селлеры с числом заказов на один адрес, выросшим в 2 и более раз (стр.2)
WITH daily AS (
    SELECT
        s.store_name AS "Название магазина",
        s.user_id AS "ID",
        a.street,
        a.city,
        a.state,
        a.country,
        DATE(o.created_at) AS dt,
        COUNT(o.id) AS "Кол-во заказов"
    FROM Orders o
    JOIN OrderItems oi ON oi.order_id = o.id
    JOIN Products p ON p.id = oi.product_id
    JOIN Sellers s ON p.seller_id = s.id
    JOIN Addresses a ON s.user_id = a.user_id
    GROUP BY s.store_name, s.user_id, a.street, a.city, a.state, a.country, DATE(o.created_at)
),
with_lag AS (
    SELECT
        "Название магазина",
        "ID",
        dt AS "Дата",
        street,
        city,
        state,
        country,
        "Кол-во заказов",
        LAG("Кол-во заказов") OVER (
            PARTITION BY "Название магазина", "ID", street, city, state, country
            ORDER BY dt
        ) AS "Кол-во заказов вчера"
    FROM daily
),
rated AS (
    SELECT
        CONCAT(country, ', ', state, ', ', city, ', ', street) AS "Адрес",
        "Название магазина",
        "ID",
        "Дата",
        "Кол-во заказов",
        "Кол-во заказов вчера",
        CASE
            WHEN "Кол-во заказов вчера" > 0 THEN ROUND("Кол-во заказов"::numeric / "Кол-во заказов вчера", 2)
            ELSE NULL
        END AS "Коэффициент"
    FROM with_lag
)
SELECT "Дата", "ID", "Название магазина", "Адрес", "Кол-во заказов", "Кол-во заказов вчера", "Коэффициент"
FROM rated
WHERE "Коэффициент" >= 2
ORDER BY "Коэффициент" DESC, "Название магазина", "Дата";

--Увеличение цены (стр.2)
SELECT 
    p.seller_id AS "ID",
    s.store_name AS "НАЗВАНИЕ МАГАЗИНА",
    p.id AS "ID ПРОДУКТА",
    p.name AS "ПРОДУКТ",
    MIN(oi.price::numeric) AS "МИНИМАЛЬНАЯ ЦЕНА",
    MAX(oi.price::numeric) AS "МАКСИМАЛЬНАЯ ЦЕНА",
    ROUND(MAX(oi.price::numeric)::numeric / NULLIF(MIN(oi.price::numeric), 0), 2) AS "КОЭФФИЦИЕНТ УВЕЛИЧЕНИЯ ЦЕНЫ",
    MAX(DATE(o.created_at)) AS "ДАТА"
FROM OrderItems oi
JOIN Orders o ON oi.order_id = o.id
JOIN Products p ON oi.product_id = p.id
JOIN Sellers s ON p.seller_id = s.id
GROUP BY p.seller_id, s.store_name, p.id, p.name
ORDER BY "КОЭФФИЦИЕНТ УВЕЛИЧЕНИЯ ЦЕНЫ" DESC;

--% селлеров с выручкой > 50 000 ₽ в первый месяц (стр.3)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else '' %}
{% set to_dt   = to_dttm.isoformat()   if (to_dttm   and to_dttm   is not string) else '' %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
SELECT
    ROUND(100.0 * COUNT(*) FILTER (WHERE fm_revenue > 50000)
          / NULLIF(COUNT(*), 0), 1) AS "ДОЛЯ УСПЕШНЫХ НОВИЧКОВ, %",
    MAX(store_month) AS "ДАТА"
FROM (
    SELECT s.id,
           DATE_TRUNC('month', s.created_at) AS store_month,
           COALESCE(fm.fm_revenue, 0) AS fm_revenue
    FROM sellers s
    LEFT JOIN (
        SELECT s2.id AS seller_id, SUM(oi.quantity * oi.price) AS fm_revenue
        FROM sellers s2
        JOIN products p    ON p.seller_id = s2.id
        JOIN orderitems oi ON oi.product_id = p.id
        JOIN orders o      ON o.id = oi.order_id
        WHERE o.status = 'delivered'
          AND o.created_at >= s2.created_at
          AND o.created_at <  s2.created_at + INTERVAL '1 month'
        {% if from_dt %}AND o.created_at >= '{{ from_dt }}'{% endif %}
        {% if to_dt %}AND o.created_at <= '{{ to_dt }}'{% endif %}
        {% if seller_f %}AND s2.store_name IN ({% for v in seller_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
        {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
        {% if cats %}AND p.category_id IN (
            SELECT c2.id FROM categories c2
            WHERE c2.name IN ({% for v in cats %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %})
        ){% endif %}
        GROUP BY 1
    ) fm ON fm.seller_id = s.id
) t;


--% селлеров, у которые не было продаж последние 3 месяца (стр. 3)
 {% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
WITH bounds AS (
SELECT MAX(o.created_at) AS max_order_date
FROM orders o
JOIN orderitems oi ON oi.order_id = o.id
JOIN products p ON p.id = oi.product_id
JOIN categories c ON c.id = p.category_id
WHERE o.status = 'delivered'
{% if from_dttm %}AND o.created_at >= '{{ from_dt }}'{% endif %}
{% if to_dttm %}AND o.created_at <= '{{ to_dt }}'{% endif %}
{% if cats %}AND c.name IN ({% for v in cats %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
),
last_sales AS (
SELECT s.id, MAX(o.created_at) AS last_order_date
FROM sellers s
LEFT JOIN products p ON p.seller_id = s.id
LEFT JOIN orderitems oi ON oi.product_id = p.id
LEFT JOIN orders o ON o.id = oi.order_id AND o.status = 'delivered'
GROUP BY 1
)
SELECT
ROUND(COUNT(*) FILTER (
WHERE last_order_date IS NULL
OR last_order_date < (SELECT max_order_date FROM bounds) - INTERVAL '3 months'
)::numeric / NULLIF(COUNT(*), 0), 4) AS "ДОЛЯ БЕЗ ПРОДАЖ ЗА 3 МЕСЯЦА",
(SELECT max_order_date FROM bounds) AS "ОТСЧЁТНАЯ ДАТА"
FROM last_sales;

 --% селлеров, у которых не было продаж никогда (стр. 3)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else '' %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else '' %}
WITH bounds AS (
SELECT COALESCE(MAX(o.created_at), NOW()) AS ref_date
FROM orders o
JOIN orderitems oi ON oi.order_id = o.id
JOIN products p ON p.id = oi.product_id
JOIN categories c ON c.id = p.category_id
WHERE o.status = 'delivered'
{% if from_dt %}AND o.created_at >= '{{ from_dt }}'{% endif %}
{% if to_dt %}AND o.created_at <= '{{ to_dt }}'{% endif %}
{% if cats %}AND c.name IN ({% for v in cats %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
),
per_seller AS (
SELECT s.id, COUNT(DISTINCT o.id) AS order_cnt
FROM sellers s
LEFT JOIN products p ON p.seller_id = s.id
LEFT JOIN orderitems oi ON oi.product_id = p.id
LEFT JOIN orders o ON o.id = oi.order_id AND o.status = 'delivered'
{% if from_dt %}AND o.created_at >= '{{ from_dt }}'{% endif %}
{% if to_dt %}AND o.created_at <= '{{ to_dt }}'{% endif %}
{% if cats %}AND p.category_id IN (
SELECT c2.id FROM categories c2
WHERE c2.name IN ({% for v in cats %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %})
){% endif %}
GROUP BY 1
)
SELECT
ROUND(COUNT(*) FILTER (WHERE order_cnt = 0)::numeric
/ NULLIF(COUNT(*), 0), 4) AS "ДОЛЯ БЕЗ ЗАКАЗОВ",
(SELECT ref_date FROM bounds) AS "ДАТА"
FROM per_seller; 

--ТОП-10 селлеров по продажам (стр. 3)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
{% set grain_f = filter_values('srez') %}
{% set grain = 'month' if 'Месяц' in grain_f
            else 'quarter' if 'Квартал' in grain_f
            else 'year' if 'Год' in grain_f
            else 'month' %}
WITH sales AS (
    SELECT
        s.store_name,
        o.created_at,
        oi.quantity * oi.price AS amount
    FROM orderitems oi
    JOIN orders o   ON o.id = oi.order_id
    JOIN products p ON p.id = oi.product_id
    JOIN categories c ON c.id = p.category_id
    JOIN sellers s  ON s.id = p.seller_id
    WHERE o.status = 'delivered'
    {% if from_dttm %}AND o.created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dttm %}AND o.created_at <= '{{ to_dt }}'{% endif %}
    {% if cats %}AND c.name IN ({% for v in cats %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
),
ref AS (
    SELECT MAX(created_at) AS max_date FROM sales
),
period_sales AS (
    SELECT s.store_name, s.amount
    FROM sales s
    CROSS JOIN ref r
    WHERE s.created_at >= DATE_TRUNC('{{ grain }}', r.max_date)
),
agg AS (
    SELECT store_name, SUM(amount) AS revenue
    FROM period_sales
    GROUP BY 1
),
ranked AS (
    SELECT store_name, revenue,
           DENSE_RANK() OVER (ORDER BY revenue DESC) AS rnk
    FROM agg
)
SELECT
    CASE WHEN rnk <= 10 THEN store_name ELSE 'Другие' END AS seller_label,
    SUM(revenue) AS revenue
FROM ranked
GROUP BY 1
ORDER BY revenue DESC;

--ТОП категорий по продажам (стр. 3)
{% set cats     = filter_values('category_name') %}
{% set seller_f = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt   = to_dttm.isoformat()   if (to_dttm   and to_dttm   is not string) else (to_dttm   or '') %}
{% set grain_f = filter_values('srez') %}
{% set grain = 'month' if 'Месяц' in grain_f
            else 'quarter' if 'Квартал' in grain_f
            else 'year' if 'Год' in grain_f
            else 'month' %}
WITH sales AS (
    SELECT
        c.name AS category_name,
        s.store_name AS seller_name,
        p.name AS product_name,
        o.created_at,
        oi.quantity * oi.price AS amount
    FROM orderitems oi
    JOIN orders o     ON o.id = oi.order_id
    JOIN products p   ON p.id = oi.product_id
    JOIN categories c ON c.id = p.category_id
    JOIN sellers s    ON s.id = p.seller_id
    WHERE o.status = 'delivered'
    {% if from_dttm %}AND o.created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dttm %}AND o.created_at <= '{{ to_dt }}'{% endif %}
    {% if cats %}AND c.name IN ({% for v in cats %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if seller_f %}AND s.store_name IN ({% for v in seller_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
),
ref AS (
    SELECT MAX(created_at) AS max_date FROM sales
),
period_sales AS (
    SELECT sales.category_name, sales.amount
    FROM sales
    CROSS JOIN ref r
    WHERE sales.created_at >= DATE_TRUNC('{{ grain }}', r.max_date)
)
SELECT
    category_name,
    SUM(amount) AS revenue
FROM period_sales
GROUP BY 1
ORDER BY revenue DESC;

-- АВС - анализ селлеров (стр. 3)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
{% set grain_f = filter_values('srez') %}
{% set grain = 'month' if 'Месяц' in grain_f
            else 'quarter' if 'Квартал' in grain_f
            else 'year' if 'Год' in grain_f
            else 'month' %}
WITH sales AS (
    SELECT
        s.store_name,
        o.created_at,
        oi.quantity * oi.price AS amount,
        oi.quantity AS qty
    FROM orderitems oi
    JOIN orders o       ON o.id = oi.order_id
    JOIN products p     ON p.id = oi.product_id
    JOIN categories c   ON c.id = p.category_id
    JOIN sellers s      ON s.id = p.seller_id
    WHERE o.status = 'delivered'
    {% if from_dttm %}AND o.created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dttm %}AND o.created_at <= '{{ to_dt }}'{% endif %}
    {% if cats %}AND c.name IN ({% for v in cats %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
),
ref AS (
    SELECT MAX(created_at) AS max_date FROM sales
),
period_sales AS (
    SELECT sales.store_name, sales.amount, sales.qty
    FROM sales
    CROSS JOIN ref r
    WHERE sales.created_at >= DATE_TRUNC('{{ grain }}', r.max_date)
),
agg AS (
    SELECT store_name, SUM(amount) AS revenue, SUM(qty) AS qty
    FROM period_sales
    GROUP BY 1
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (ORDER BY revenue DESC, store_name) AS rn
    FROM agg
),
cum AS (
    SELECT *,
        SUM(revenue) OVER (ORDER BY revenue DESC, store_name) AS cum_rev,
        SUM(revenue) OVER () AS total_rev,
        SUM(qty)     OVER (ORDER BY revenue DESC, store_name) AS cum_qty,
        SUM(qty)     OVER () AS total_qty
    FROM ranked
)
SELECT
    store_name                                                   AS "МАГАЗИН",
    revenue                                                      AS "ВЫРУЧКА",
    qty                                                          AS "КОЛИЧЕСТВО ТОВАРОВ",
    ROUND(100.0 * cum_rev / NULLIF(total_rev, 0), 2)             AS "НАКОПЛЕННАЯ ВЫРУЧКА, %",
    ROUND(100.0 * cum_qty / NULLIF(total_qty, 0), 2)             AS "НАКОПЛЕННОЕ КОЛИЧЕСТВО, %",
    CASE WHEN 100.0 * cum_rev / NULLIF(total_rev, 0) <= 80 THEN 'A'
         WHEN 100.0 * cum_rev / NULLIF(total_rev, 0) <= 95 THEN 'B'
         ELSE 'C' END                                            AS "ABC ПО ВЫРУЧКЕ",
    CASE WHEN 100.0 * cum_qty / NULLIF(total_qty, 0) <= 80 THEN 'A'
         WHEN 100.0 * cum_qty / NULLIF(total_qty, 0) <= 95 THEN 'B'
         ELSE 'C' END                                            AS "ABC ПО КОЛИЧЕСТВУ",
    CASE WHEN 100.0 * cum_rev / NULLIF(total_rev, 0) <= 80 AND 100.0 * cum_qty / NULLIF(total_qty, 0) <= 80 THEN 'A/A'
         WHEN 100.0 * cum_rev / NULLIF(total_rev, 0) > 95 AND 100.0 * cum_qty / NULLIF(total_qty, 0) > 95 THEN 'C/C'
         ELSE (CASE WHEN 100.0 * cum_rev / NULLIF(total_rev, 0) <= 80 THEN 'A'
                    WHEN 100.0 * cum_rev / NULLIF(total_rev, 0) <= 95 THEN 'B'
                    ELSE 'C' END)
              || '/' ||
              (CASE WHEN 100.0 * cum_qty / NULLIF(total_qty, 0) <= 80 THEN 'A'
                    WHEN 100.0 * cum_qty / NULLIF(total_qty, 0) <= 95 THEN 'B'
                    ELSE 'C' END)
    END                                                          AS "ОБЩАЯ КАТЕГОРИЯ ABC"
FROM cum
ORDER BY revenue DESC;

 --Распределение селлеров по продажам (стр. 3)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set product_f = filter_values('product_name') %}
{% set grain_f = filter_values('srez') %}
{% set grain = 'month' if 'Месяц' in grain_f
            else 'quarter' if 'Квартал' in grain_f
            else 'year' if 'Год' in grain_f
            else 'month' %}
WITH sales AS (
    SELECT s.id, o.created_at, oi.quantity * oi.price AS amount
    FROM orderitems oi
    JOIN orders o   ON o.id = oi.order_id
    JOIN products p ON p.id = oi.product_id
    JOIN categories c ON c.id = p.category_id
    JOIN sellers s  ON s.id = p.seller_id
    WHERE o.status = 'delivered'
    {% if from_dttm %}AND o.created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dttm %}AND o.created_at <= '{{ to_dt }}'{% endif %}
    {% if cats %}AND c.name IN ({% for v in cats %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
),
ref AS (
    SELECT MAX(created_at) AS max_date FROM sales
),
period_sales AS (
    SELECT sales.id, sales.amount
    FROM sales
    CROSS JOIN ref r
    WHERE sales.created_at >= DATE_TRUNC('{{ grain }}', r.max_date)
),
agg AS (
    SELECT id, SUM(amount) AS revenue FROM period_sales GROUP BY 1
)
SELECT
    CASE
        WHEN revenue < 2500    THEN '0 - 2.5 тыс.'
        WHEN revenue < 5000    THEN '2.5 - 5 тыс.'
        WHEN revenue < 7500    THEN '5 - 7.5 тыс.'
        WHEN revenue < 10000   THEN '7.5 - 10 тыс.'
        WHEN revenue < 20000   THEN '10 - 20 тыс.'
        WHEN revenue < 30000   THEN '20 - 30 тыс.'
        WHEN revenue < 50000   THEN '30 - 50 тыс.'
        ELSE '50 тыс.+'
    END AS revenue_bucket,
    COUNT(*) AS sellers_cnt
FROM agg
GROUP BY 1
ORDER BY MIN(revenue);

--Датасет для анализа оценок (стр.4)
SELECT
    r.id                    AS rating_id,
    r.rating                AS rating,
    r.created_at            AS created_at,
    r.created_at::date      AS rating_date,      
    p.id                    AS product_id,
    p.name                  AS product_name,
    s.id                    AS seller_id,
    s.store_name            AS store_name,       
    s.store_name            AS seller_name,      
    c.name                  AS category_name
FROM public.products p
JOIN public.sellers s     ON p.seller_id = s.id
JOIN public.categories c  ON p.category_id = c.id
LEFT JOIN public.rating r ON p.id = r.product_id
WHERE r.created_at::date <= '2023-09-24';

--% селлеров и товаров с оценкой ниже 3,5 (стр.4)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
WITH seller_agg AS (
    SELECT s.id,
           AVG(r.rating) AS avg_rating,
           COUNT(r.id)   AS reviews
    FROM sellers s
    LEFT JOIN products p ON p.seller_id = s.id
    LEFT JOIN rating r   ON r.product_id = p.id
      {% if from_dttm %}AND r.created_at >= '{{ from_dt }}'{% endif %}
      {% if to_dttm %}AND r.created_at <= '{{ to_dt }}'{% endif %}
    WHERE 1 = 1
    {% if seller_f %}AND s.store_name IN ({% for v in seller_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    GROUP BY 1
),
product_agg AS (
    SELECT p.id,
           AVG(r.rating) AS avg_rating,
           COUNT(r.id)   AS reviews
    FROM products p
    LEFT JOIN rating r ON r.product_id = p.id
      {% if from_dttm %}AND r.created_at >= '{{ from_dt }}'{% endif %}
      {% if to_dttm %}AND r.created_at <= '{{ to_dt }}'{% endif %}
    WHERE 1 = 1
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if seller_f %}AND p.seller_id IN (
        SELECT s2.id FROM sellers s2
        WHERE s2.store_name IN ({% for v in seller_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %})
    ){% endif %}
    GROUP BY 1
)
SELECT
    ROUND(COUNT(*) FILTER (WHERE avg_rating < 3.5)::numeric
          / NULLIF(COUNT(avg_rating), 0), 3) AS "ДОЛЯ СЕЛЛЕРОВ НИЖЕ 3,5",
    (SELECT ROUND(COUNT(*) FILTER (WHERE avg_rating < 3.5)::numeric
                  / NULLIF(COUNT(avg_rating), 0), 3)
     FROM product_agg) AS "ДОЛЯ ТОВАРОВ НИЖЕ 3,5",
    COALESCE((SELECT MAX(r.created_at) FROM rating r
              WHERE 1 = 1
              {% if from_dttm %}AND r.created_at >= '{{ from_dt }}'{% endif %}
              {% if to_dttm %}AND r.created_at <= '{{ to_dt }}'{% endif %}
             ), NOW()) AS "ДАТА"
FROM seller_agg;

--Динамика средней оценки (стр.4)
SELECT
    r.created_at,
    r.rating,
    o.avg_all,
    s.store_name AS seller_name,
    p.name       AS product_name
FROM rating r
JOIN products p ON p.id = r.product_id
JOIN sellers s  ON s.id = p.seller_id
CROSS JOIN (SELECT ROUND(AVG(rating), 2) AS avg_all FROM rating) o
WHERE r.created_at::date <= '2023-09-24';

--ТОП-30 селлеров с самыми высокими и низкими оценками (стр.4)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
WITH agg AS (
    SELECT s.store_name AS store_name,
           AVG(r.rating)        AS avg_rating,
           COUNT(*)             AS reviews,
           COUNT(DISTINCT p.id) AS products
    FROM rating r
    JOIN products p   ON p.id = r.product_id
    JOIN sellers s    ON s.id = p.seller_id
    JOIN categories c ON c.id = p.category_id
    WHERE 1 = 1
    {% if from_dttm %}AND r.created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dttm %}AND r.created_at <= '{{ to_dt }}'{% endif %}
    {% if seller_f %}AND s.store_name IN ({% for v in seller_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    GROUP BY 1
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (ORDER BY avg_rating DESC, reviews DESC) AS hi,
        ROW_NUMBER() OVER (ORDER BY avg_rating ASC,  reviews DESC) AS lo
    FROM agg
)
SELECT store_name,
       ROUND(avg_rating::numeric, 2) AS avg_rating,
       reviews,
       products,
       side
FROM (
    SELECT store_name, avg_rating, reviews, products, 'highest' AS side FROM ranked WHERE hi <= 30
    UNION ALL
    SELECT store_name, avg_rating, reviews, products, 'lowest'  AS side FROM ranked WHERE lo <= 30
) t;

--ТОП категорий с самыми высокими и низкими оценками (стр.4)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
WITH agg AS (
    SELECT c.name AS category_name,
           AVG(r.rating) AS avg_rating,
           COUNT(*)      AS reviews
    FROM rating r
    JOIN products p   ON p.id = r.product_id
    JOIN categories c ON c.id = p.category_id
    JOIN sellers s    ON s.id = p.seller_id
    WHERE 1 = 1
    {% if from_dttm %}AND r.created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dttm %}AND r.created_at <= '{{ to_dt }}'{% endif %}
    {% if seller_f %}AND s.store_name IN ({% for v in seller_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    GROUP BY 1
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (ORDER BY avg_rating DESC, reviews DESC) AS hi,
        ROW_NUMBER() OVER (ORDER BY avg_rating ASC,  reviews DESC) AS lo
    FROM agg
)
SELECT category_name, ROUND(avg_rating::numeric, 2) AS avg_rating, reviews, side
FROM (
    SELECT category_name, avg_rating, reviews, 'highest' AS side FROM ranked WHERE hi <= 5
    UNION ALL
    SELECT category_name, avg_rating, reviews, 'lowest'  AS side FROM ranked WHERE lo <= 5
) t;

-- RFM анализ (стр. 4)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt = to_dttm.isoformat() if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
WITH sales AS (
    SELECT user_id, created_at, total_amount
    FROM orders
    WHERE status = 'delivered'
    {% if from_dttm %}AND created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dttm %}AND created_at <= '{{ to_dt }}'{% endif %}
),
bounds AS (
    SELECT MAX(created_at) AS max_dt FROM sales
),
per_user AS (
    SELECT user_id,
           MAX(created_at)   AS last_order,
           COUNT(*)          AS frequency,
           SUM(total_amount) AS monetary
    FROM sales
    GROUP BY 1
),
scored AS (
    SELECT pu.user_id,
           DATE_PART('day', (SELECT max_dt FROM bounds) - pu.last_order) AS recency_days,
           pu.frequency,
           pu.monetary,
           CASE WHEN DATE_PART('day', (SELECT max_dt FROM bounds) - pu.last_order) <= 8  THEN 3
                WHEN DATE_PART('day', (SELECT max_dt FROM bounds) - pu.last_order) <= 20 THEN 2
                ELSE 1 END AS recency_score,
           CASE WHEN pu.frequency >= 3 THEN 3
                WHEN pu.frequency = 2 THEN 2
                ELSE 1 END AS frequency_score,
           CASE WHEN pu.monetary >= 4350 THEN 3
                WHEN pu.monetary >= 2293 THEN 2
                ELSE 1 END AS monetary_score
    FROM per_user pu
),
ranked AS (
    SELECT *,
           (recency_score + frequency_score + monetary_score) AS value_score,
           RANK() OVER (ORDER BY (recency_score + frequency_score + monetary_score) DESC) AS value_rank
    FROM scored
)
SELECT
    user_id,
    recency_days,
    frequency,
    monetary,
    value_score,
    value_rank,
    recency_score::text || frequency_score::text || monetary_score::text AS rfm_code,
    CASE
        WHEN recency_score = 3 AND frequency_score = 3 AND monetary_score = 3 THEN 'Чемпионы'
        WHEN recency_score = 3 AND frequency_score = 2 AND monetary_score IN (1, 2, 3) THEN 'Развивающиеся'
        WHEN recency_score = 3 AND frequency_score = 1 AND monetary_score IN (1, 2, 3) THEN 'Новички'
        WHEN recency_score = 2 AND frequency_score = 3 AND monetary_score IN (1, 2, 3) THEN 'Лояльные спящие'
        WHEN recency_score = 2 AND frequency_score IN (1, 2) AND monetary_score IN (1, 2, 3) THEN 'Спящие'
        WHEN recency_score = 1 AND frequency_score IN (2, 3) AND monetary_score IN (1, 2, 3) THEN 'Лояльные, потерявшие активность'
        WHEN recency_score = 1 AND frequency_score = 1 AND monetary_score IN (1, 2, 3) THEN 'Потерянные'
        ELSE CASE
                 WHEN recency_score = 3 THEN 'Новички'
                 WHEN recency_score = 2 THEN 'Спящие'
                 ELSE 'Потерянные'
             END
    END AS customer_segment
FROM ranked;

-- Когортный анализ (стр. 4)
{% set cats = filter_values('category_name') %}
{% set from_dt = from_dttm.isoformat() if (from_dttm and from_dttm is not string) else (from_dttm or '') %}
{% set to_dt   = to_dttm.isoformat()   if (to_dttm and to_dttm is not string) else (to_dttm or '') %}
{% set seller_f  = filter_values('seller_name') %}
{% set product_f = filter_values('product_name') %}
WITH sales AS (
    SELECT o.user_id, o.created_at
    FROM orders o
    WHERE o.status = 'delivered'
    {% if from_dt %}AND o.created_at >= '{{ from_dt }}'{% endif %}
    {% if to_dt %}AND o.created_at <= '{{ to_dt }}'{% endif %}
    {% if seller_f or product_f or cats %}
    AND EXISTS (
        SELECT 1
        FROM orderitems oi
        JOIN products p    ON p.id = oi.product_id
        JOIN sellers s     ON s.id = p.seller_id
        JOIN categories c  ON c.id = p.category_id
        WHERE oi.order_id = o.id
        {% if seller_f %}AND s.store_name IN ({% for v in seller_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
        {% if product_f %}AND p.name IN ({% for v in product_f %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
        {% if cats %}AND c.name IN ({% for v in cats %}'{{ v | replace("'", "''") }}'{{ ", " if not loop.last }}{% endfor %}){% endif %}
    )
    {% endif %}
),
bounds AS (
    SELECT MAX(created_at) AS max_dt FROM sales
),
cohorts AS (
    SELECT user_id, MIN(DATE_TRUNC('week', created_at)) AS cohort_week
    FROM sales
    GROUP BY 1
),
grids AS (
    SELECT c.user_id, c.cohort_week, w.week_offset
    FROM cohorts c
    CROSS JOIN (VALUES (0), (1), (2), (3), (4)) AS w(week_offset)
    WHERE c.cohort_week + (w.week_offset::text || ' weeks')::interval
          <= (SELECT max_dt FROM bounds)
),
flagged AS (
    SELECT g.user_id, g.cohort_week, g.week_offset,
           EXISTS (
               SELECT 1 FROM sales s
               WHERE s.user_id = g.user_id
                 AND s.created_at >= g.cohort_week + (g.week_offset::text || ' weeks')::interval
           ) AS retained
    FROM grids g
)
SELECT
    TO_CHAR(cohort_week, 'YYYY-MM-DD') AS cohort,
    week_offset AS cutoff_weeks,
    ROUND(100.0 * COUNT(*) FILTER (WHERE retained) / COUNT(*), 1) AS retained_pct,
    COUNT(*) AS cohort_size
FROM flagged
GROUP BY 1, 2
ORDER BY 1, 2;

