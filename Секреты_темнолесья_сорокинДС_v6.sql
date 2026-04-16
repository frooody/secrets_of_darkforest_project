/* Проект «Секреты Тёмнолесья»
 * Цель проекта: изучить влияние характеристик игроков и их игровых персонажей 
 * на покупку внутриигровой валюты «райские лепестки», а также оценить 
 * активность игроков при совершении внутриигровых покупок
 * 
 * Автор: Сорокин Денис Сергеевич
 * Дата: 01.12.2025
*/

-- Часть 1. Исследовательский анализ данных
-- Задача 1. Исследование доли платящих игроков

-- 1.1. Доля платящих пользователей по всем данным:

SELECT 
	count(*) 											AS totaly_players, 
	sum(payer)											AS totaly_payer_players,
	round(sum(payer)::NUMERIC  / count(*), 3)			AS relation_payer_to_all
FROM fantasy.users u;

-- 1.2. Доля платящих пользователей в разрезе расы персонажа:

SELECT 
	r.race												AS race,
	sum(u.payer)										AS payer_count,
	count(u.id)											AS player_count,
	round(sum(u.payer)::NUMERIC  / count(u.id), 3)		AS relation_race_payer_to_all
FROM fantasy.users u
LEFT JOIN fantasy.race r ON u.race_id = r.race_id 
GROUP BY r.race;


-- Задача 2. Исследование внутриигровых покупок

-- 2.1. Статистические показатели по полю amount:

SELECT 
	count(transaction_id)								AS transaction_count,
	sum(amount)											AS summary_amount,
	min(amount)											AS min_amount,
	max(amount)											AS max_amount,
	avg(amount)											AS avg_amount,
	percentile_disc(0.5) WITHIN GROUP (ORDER BY amount) AS mediana_amount,
	stddev(amount)										AS stddev_amount 
FROM fantasy.events e
WHERE amount <> 0;

-- 2.2: Аномальные нулевые покупки:

SELECT COUNT(transaction_id) 															AS count_pay,
       COUNT(transaction_id) FILTER (WHERE amount = 0) 									AS count_null_pay,
       COUNT(transaction_id) FILTER (WHERE amount = 0) / COUNT(transaction_id)::FLOAT 	AS percent_pay
FROM fantasy.events e;

-- 2.3: Популярные эпические предметы:

WITH epic_items AS (
	SELECT
		e.*,
		i.game_items		
		FROM  fantasy.events e 
	LEFT JOIN fantasy.items i ON e.item_code = i.item_code
	WHERE amount <> 0
)
SELECT 
	game_items																		AS game_item,
	count(*)																		AS item_count,
	count(*)::NUMERIC / (SELECT	count(*) FROM epic_items)							AS item_count_realtion,
	count(DISTINCT id)::NUMERIC / (SELECT count(DISTINCT id) FROM epic_items)		AS user_count_realtion
FROM epic_items
GROUP BY game_items
ORDER BY item_count desc;

-- Часть 2. Решение ad hoc-задачbи
-- Задача: Зависимость активности игроков от расы персонажа:

WITH total_users AS (
	SELECT 
		r.race,
		count(DISTINCT u.id) AS cnt_user_id
	FROM fantasy.users u
	LEFT JOIN fantasy.race r ON u.race_id = r.race_id 
	GROUP BY r.race
),
relation_buyer_users AS (
	SELECT 
		r.race,
		count(DISTINCT e.id)::NUMERIC / count(DISTINCT  u.id) AS buyers_to_all,
        COUNT(DISTINCT u.id) FILTER (WHERE e.amount <> 0 AND u.payer = 1)::NUMERIC / count(DISTINCT e.id) FILTER (WHERE e.amount <> 0) AS payers_to_buyers,
		COUNT(DISTINCT u.id) FILTER (WHERE e.amount <> 0 AND u.payer = 1) AS payers_cnt,
		count(DISTINCT e.id) FILTER (WHERE e.amount <> 0) AS buyers_cnt
	FROM fantasy.users u 
	LEFT JOIN fantasy.race r ON u.race_id = r.race_id 
	LEFT JOIN fantasy.events e ON u.id = e.id
	GROUP BY r.race
),
user_activity AS (
    SELECT
        r.race,
        u.id 														AS user_id,
        COUNT(e.transaction_id) 									AS cnt_trs,
        AVG(e.amount) 												AS avg_amount,
        SUM(e.amount) 												AS sum_amount
    FROM fantasy.users u
    LEFT JOIN fantasy.race r ON u.race_id = r.race_id
    LEFT JOIN fantasy.events e ON u.id = e.id
    WHERE e.amount  <> 0
    GROUP BY r.race, u.id
),
user_activity_total AS (
    SELECT
        ua.race,
        COUNT(e.transaction_id) / count(DISTINCT e.id)  FILTER (WHERE e.amount <> 0)  	AS avg_cnt_trs,
        sum(e.amount) / count(e.transaction_id)  FILTER (WHERE e.amount <> 0)			AS avg_amount_total,
        SUM(e.amount) / count(DISTINCT e.id)  FILTER (WHERE e.amount <> 0)				AS avg_sum_amount
    FROM user_activity ua
    LEFT JOIN fantasy.events e ON ua.user_id = e.id 
    GROUP BY race
)
SELECT 
	tu.race,
	tu.cnt_user_id,
	rbu.buyers_cnt,
	rbu.payers_cnt,
	rbu.buyers_to_all,
	rbu.payers_to_buyers,
	uat.avg_cnt_trs,
	uat.avg_amount_total,
	uat.avg_sum_amount
FROM total_users tu
INNER JOIN relation_buyer_users rbu ON tu.race = rbu.race
INNER JOIN user_activity_total uat ON tu.race = uat.race;