 /* ===================================================================================
    目的 : public.kanagawa_raw(生データ)を分析用に整形し、public.kanagawa_cleanを作成する
	入力 : kanagawa_raw
	出力 : kanagawa_clean
	方針 : 元の情報は変えず、cln_をつけて新しく作る
	　　   重複は消去せず、2件目以降にTRUEの列を作成する
    =================================================================================== */
DROP TABLE IF EXISTS kanagawa_clean CASCADE;
CREATE TABLE kanagawa_clean AS
SELECT
 /* ------- そのまま残す列 ------- */
  property_type,
  price_info_type,
  area_division,
  municipality_code,
  prefecture_name,
  municipality_name,
  district_name,
  
 /*  ------- 最寄駅 ------- */
  -- 全角英語を半角にし、()を中身ごと取り除く。空文字はNULLにする
  NULLIF(REGEXP_REPLACE(NORMALIZE(nearest_station_name, NFKC), '\(.+\)$', ''),'') AS cln_nearest_station_name,
  SUBSTRING(nearest_station_name, '\((.+)\)') AS detail_nearest_station_name,-- ()内の駅の所属・路線を別で保持
 
 /*  ------- 駅距離(分) ------- */
  -- 範囲の列は下限値に丸める (120は2H以上)
  CASE WHEN nearest_station_distance_min IS NULL THEN NULL
    WHEN nearest_station_distance_min = '30分～60分' THEN 30
    WHEN nearest_station_distance_min = '1H～1H30' THEN 60
    WHEN nearest_station_distance_min = '1H30～2H' THEN 90
    WHEN nearest_station_distance_min = '2H～' THEN 120
    ELSE nearest_station_distance_min::INTEGER END AS cln_nearest_station_distance_min,
  -- 数値のみの列以外(範囲のある列)を残す (数値はNULL)
  CASE WHEN nearest_station_distance_min IS NULL OR nearest_station_distance_min ~ '^[0-9]+$' THEN NULL
	ELSE nearest_station_distance_min END AS ambiguous_nearest_station_distance_min,

 /*  ------- 価格 ------- */
  -- 中の数値の大きさに合わせて数値化
  trade_price_total::BIGINT AS cln_trade_price_total,
  tsubo_unit_price::INTEGER AS cln_tsubo_unit_price,

 /*  ------- 間取り・面積 ------- */
  NORMALIZE(floor_plan, NFKC) AS cln_floor_plan, -- 全角を半角にする
  NULLIF(REGEXP_REPLACE(area_sqm, '[^0-9]+', '', 'g'), '')::INTEGER AS cln_area_sqm, -- 数値以外の文字を除いて数値化
  area_sqm LIKE '%以上' AS is_area_sqm_capped, -- 「以上」とつく列はTRUE

 /*  ------- ㎡単価 ------- */
  trade_price_per_sqm::INTEGER AS cln_trade_price_per_sqm, -- 数値化

 /*  ------- そのまま残す ------- */
  land_shape,

 /*  ------- 接道長さ ------- */
  NULLIF(REGEXP_REPLACE(frontage, '[^0-9.]+', '', 'g'), '')::NUMERIC AS cln_frontage, -- 数値と.(ピリオド)以外を取り除いて数値化。空文字はNULLにする
  frontage LIKE '%以上' AS is_frontage_capped, -- 「以上」とつく列はTRUE

 /*  ------- 延床面積 ------- */
  NULLIF(REGEXP_REPLACE(total_floor_area_sqm, '[^0-9]+', '', 'g'), '')::INTEGER AS cln_total_floor_area_sqm, -- 数値以外を取り除いて数値化。空文字はNULLにする
  total_floor_area_sqm LIKE '%未満' OR total_floor_area_sqm LIKE '%以上' AS is_total_floor_area_sqm_capped, -- 「未満」「以上」とつく列はTRUE

 /*  ------- 建築年 ------- */
  SUBSTRING(building_year, '^[0-9]{4}')::INTEGER AS cln_building_year, -- 左側4桁を抜き取り「年」を取って数値化
  building_year = '戦前' AS is_building_year_beforewar, -- 「戦前」の列はTRUE

 /*  ------- 構造 ------- */
  NORMALIZE(building_structure, NFKC) AS cln_building_structure, -- 全角英語を半角にする

 /*  ------- そのまま残す ------- */
  land_use,
  intended_use,
  front_road_direction,
  front_road_type,

 /*  ------- 前面道路幅 ------- */
  front_road_width_m::NUMERIC AS cln_front_road_width_m, -- 数値化

 /*  ------- 都市計画 ------- */
  NORMALIZE(urban_planning, NFKC) AS cln_urban_planning, -- 全角英語を半角にする

 /* ------- 建ぺい率・容積率 ------- */
  -- 数値化
  building_coverage_ratio_pct::INTEGER AS cln_building_coverage_ratio_pct,
  floor_area_ratio_pct::INTEGER AS cln_floor_area_ratio_pct,

 /* ------- 記載四半期 ------- */
  -- それぞれ年と四半期の数値を抜き出して、四半期は初日に丸めて日付関数にする
  MAKE_DATE(SUBSTRING(trade_period, '^[0-9]{4}')::INTEGER,
           (SUBSTRING(trade_period, '年第(\d)四半期')::INTEGER - 1) * 3 + 1, 1) AS cln_trade_period,

 /* ------- そのまま残す ------- */
  renovation,
  transaction_circumstances,

 /* ------- 重複判定 ------- */
  -- 全行重複の列番号で、2番目以降はTRUE
  2 <= ROW_NUMBER() OVER (PARTITION BY property_type,price_info_type,area_division,municipality_code,prefecture_name,municipality_name,
                                       district_name,nearest_station_name,nearest_station_distance_min,trade_price_total,tsubo_unit_price,
                                       floor_plan,area_sqm,trade_price_per_sqm,land_shape,frontage,total_floor_area_sqm,building_year,
                                       building_structure,land_use,intended_use,front_road_direction,front_road_type,front_road_width_m,
                                       urban_planning,building_coverage_ratio_pct,floor_area_ratio_pct,trade_period,renovation,
                                       transaction_circumstances ORDER BY all_id) AS is_duplicate,
  all_id
FROM public.kanagawa_raw;
