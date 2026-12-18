/* =====================================================================
   00_create_raw.sql
   目的  : 生データ(CSV)を取り込むための入れ物 public.kanagawa_raw を作る
   方針  : 全列 TEXT で受ける。型変換は 01_clean.sql 側で行う
           (「30分～60分」「2,000㎡以上」のような文字列が混ざっているため)
           all_id は元データにはない。取り込み順に自動で振る連番(SERIAL)。
           01_clean.sql の重複判定で「どちらを1件目にするか」を決めるのに使う
   ===================================================================== */

DROP TABLE IF EXISTS public.kanagawa_raw;

CREATE TABLE public.kanagawa_raw (
  property_type                TEXT,
  price_info_type              TEXT,
  area_division                TEXT,
  municipality_code            TEXT,
  prefecture_name              TEXT,
  municipality_name            TEXT,
  district_name                TEXT,
  nearest_station_name         TEXT,
  nearest_station_distance_min TEXT,
  trade_price_total            TEXT,
  tsubo_unit_price             TEXT,
  floor_plan                   TEXT,
  area_sqm                     TEXT,
  trade_price_per_sqm          TEXT,
  land_shape                   TEXT,
  frontage                     TEXT,
  total_floor_area_sqm         TEXT,
  building_year                TEXT,
  building_structure           TEXT,
  land_use                     TEXT,
  intended_use                 TEXT,
  front_road_direction         TEXT,
  front_road_type              TEXT,
  front_road_width_m           TEXT,
  urban_planning               TEXT,
  building_coverage_ratio_pct  TEXT,
  floor_area_ratio_pct         TEXT,
  trade_period                 TEXT,
  renovation                   TEXT,
  transaction_circumstances    TEXT,
  all_id                       SERIAL   -- 自動採番。CSVに値があれば、その値がそのまま入る
);

/* ---------- サンプルの取り込み(psql の場合) ----------
   all_id は SERIAL(自動採番)。CSV に値があれば、その値がそのまま入る
   空欄は NULL として入る(CSV形式の既定動作)

   \copy public.kanagawa_raw FROM 'data/sample_raw.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
*/
