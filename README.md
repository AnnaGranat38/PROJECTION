# 📊 Аналитическое портфолио — AnnaGranat38

Подборка кейсов по бизнес-анализу, моделированию данных и созданию интерактивных BI-отчётов.


## 📂 Проекты

### 💼 Дашборд продаж (Datasfera)

`Power BI` `DAX` `Power Query` `Excel`

*Обзорная страница дашборда:*

<img width="974" height="548" alt="image" src="https://github.com/user-attachments/assets/a150cb81-08ff-4d16-a486-6c1ca3fa3233" />


Многостраничный отчёт по эффективности продаж: ключевые метрики (выручка, прибыль, рентабельность, АКБ, средний чек, логистика), сегментация клиентов, иерархический анализ товаров (drill-down), региональная карта, ABC-анализ ассортимента и аудит убыточных сделок по менеджерам. 

* 📁 [Открыть проект](./DATA_SFERA_POWER_BI)


### 🛒 Дашборд продаж розничной сети «Соседушка»
`Power BI` `DAX` `Power Query`

*Обзорная страница дашборда:*

<img width="1313" height="747" alt="image" src="https://github.com/user-attachments/assets/df92fe52-7930-4992-b739-c8be1cdda990" />


Дашборд продаж розничной сети: выручка, средний чек, количество заказов, сравнительная динамика по периодам, распределение селлеров по продажам. Полностью построен в Power BI: модель данных, меры на DAX, очистка и трансформация в Power Query.

[📁 Открыть проект](https://github.com/AnnaGranat38/PROJECTION/tree/main/SALES_DASHBOARD)

---

### 📊 Аналитический дашборд маркетплейса 360° (Superset)
`Superset` `SQL` `PostgreSQL` `Jinja`

*Общая информация:*

<img width="902" height="802" alt="image" src="https://github.com/user-attachments/assets/94a1aaab-e73c-44ef-9f2d-19211e9aae26" />


Многостраничный BI-дашборд для маркетплейса в Superset: общие метрики (выручка, средний чек, количество заказов), работа с партнёрами (топ селлеров по выручке и рейтингам), самовыкупы, конкурентная среда, RFM-сегментация клиентов, когортный анализ и rolling retention, удовлетворённость клиентов.

SQL: оконные функции, CTE, когортный анализ, Jinja-шаблоны с динамической фильтрацией по периоду, селлерам, товарам и категориям. Native-фильтры, cross-фильтры, кастомная цветовая схема, условное форматирование таблиц.

[📁 Открыть проект](https://github.com/AnnaGranat38/PROJECTION/tree/main/MARKETPLACE_ANALYTICS_360_SUPERSET)

---

### 📈 RFM-анализ клиентов
`SQL` `RFM` `Когортный анализ`

*Сегментация клиентов:*

<img width="2000" height="1125" alt="image" src="https://github.com/user-attachments/assets/64f3e181-234d-4dc6-a24b-0ccd678ad843" />

Сегментация клиентов по RFM-классификации: recency, frequency, monetary. Когортный анализ продаж с оконными функциями, расчёт доли успешных новичков, rolling retention, сводная статистика по сегментам.

[📁 Открыть проект](https://github.com/AnnaGranat38/PROJECTION/tree/main/RFM_ANALYSIS)

---

### 🛍 ABC_XYZ-анализ
 `SQL` `ABC-XYZ`

*ABC/XYZ матрица:*

<img width="1252" height="410" alt="image" src="https://github.com/user-attachments/assets/db6230e1-47b1-49ac-b061-aa3f41bbd645" />

ABC/XYZ-анализ ассортимента: накопленная выручка и доля по группам, стабильность потребления, матрица совмещённых групп с рекомендациями по управлению запасами.

[📁 Открыть проект](https://github.com/AnnaGranat38/PROJECTION/tree/main/ABC_XYZ_ANALYSIS)

---

### 📗 ABC_XYZ-анализ EXCEL
`Excel` `Сводные таблицы` `Формулы`

*Дашборд Excel:*

<img width="2000" height="1494" alt="image" src="https://github.com/user-attachments/assets/01e5b235-1099-4dca-8430-57b0215d565e" />

Решения аналитических задач на формулы Excel: выполнение и прогноз плана продаж, прирост по кварталам, доли товаров, сводные таблицы по городам и супервайзерам, прогноз продаж на следующий год.

[📁 Открыть проект](https://github.com/AnnaGranat38/PROJECTION/tree/main/ABC_XYZ_ANALYSIS_EXCEL)

---

## 🧰 Стек

| Инструмент | Применение |
|---|---|
| SQL (PostgreSQL) | Оконные функции, CTE, когортный анализ, ABC/XYZ, RFM |
| Superset | BI-дашборды, Jinja-шаблоны SQL, native- и cross-фильтры |
| Metabase | BI-дашборды |
| Power BI | Дашборды, DAX-меры, Power Query |
| Excel | Сводные таблицы, сложные формулы, прогнозирование |
