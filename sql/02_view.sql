 /* ==============================================================================================================
    目的 : public.kanagawa_cleanの駅×築年数×駅距離ごとの価格表を、public.v_station_buildingyear_distanceとして作成する
	入力 : kanagawa_clean
	出力 : v_station_buildingyear_distance
    方針 : 駅ごと、築年数ごと、駅距離ごとの件数、平均価格、中央値、第１・第３四分位数、最大・最低値のVIEWを作る
	　　   平均価格から最低値までの単位は万に統一する
	　　   最低限の統計はあり（件数三件以上）、建物含む取引、すでに建っているか年内に建つ取引、重複なしに限定した表にする 
    ============================================================================================================== */

CREATE OR REPLACE VIEW public.v_station_buildingyear_distance AS
-- 築年数と未建築判定列を作る
WITH date_and_age AS (
  SELECT *,
         -- 取引時期から年を取り出し、建築年を引いて築年数を作る
         (EXTRACT(YEAR FROM cln_trade_period) - cln_building_year)::INTEGER AS building_age,
		 -- 築年数がマイナス(建築予定物件)の判定列を作る
		 COALESCE(EXTRACT(YEAR FROM cln_trade_period) - cln_building_year < 0, FALSE) AS is_future
  FROM public.kanagawa_clean
)
SELECT
-- 駅×築年数×戦前判定×駅距離で戦前判定がTRUEの場合も入れる
cln_nearest_station_name, building_age, COALESCE(is_building_year_beforewar, FALSE) AS is_building_year_beforewar, cln_nearest_station_distance_min,
COUNT(*) AS cnt, -- 件数
ROUND(AVG(cln_trade_price_total) / 10000)::INTEGER AS avg_man_price, -- 平均価格
ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY cln_trade_price_total) / 10000))::INTEGER AS q1_man_price, -- Q1
ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY cln_trade_price_total) / 10000))::INTEGER AS median_man_price, -- 中央値
ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY cln_trade_price_total) / 10000))::INTEGER AS q3_man_price, -- Q3
ROUND(MAX(cln_trade_price_total) / 10000.0)::INTEGER AS max_man_price, ROUND(MIN(cln_trade_price_total) / 10000.0)::INTEGER AS min_man_price -- 最大値と最低値
FROM date_and_age
WHERE cln_nearest_station_name IS NOT NULL
  AND (property_type = '宅地(土地と建物)' OR property_type = '中古マンション等') -- 建物を含む取引に限定
  AND NOT is_future -- 築年数がマイナスの物件を除外
  AND NOT COALESCE(is_duplicate, FALSE) -- 重複判定がTRUE以外に限定
GROUP BY cln_nearest_station_name, building_age, COALESCE(is_building_year_beforewar, FALSE), cln_nearest_station_distance_min
HAVING COUNT(*) >= 3; -- 取引件数が3件以上に限定
