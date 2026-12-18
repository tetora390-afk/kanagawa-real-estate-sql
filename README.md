# kanagawa-real-estate-sql

神奈川県の不動産取引データ(約21.7万行)を、PostgreSQL でクレンジングして、
**駅 × 築年数 × 駅距離**ごとの価格表(VIEW)を作った練習プロジェクトです。

Cleaning and analysis of Kanagawa real estate transaction data with PostgreSQL.

## やったこと

1. **クレンジング**(`sql/01_clean.sql`)
   全角・半角のばらつき、「2,000㎡以上」「30分～60分」「戦前」のような文字列を、集計できる数値や日付に直しました。
   元の列は残して、整えた列は `cln_` を付けた名前で追加しています。
2. **重複の判定**
   全部の列が同じ行(971件)は、削除せずに **2件目以降にフラグ(`is_duplicate`)** を付けました。
   同じマンションの別の部屋の可能性もあるためです。
3. **価格表(VIEW)の作成**(`sql/02_view.sql`)
   駅・築年数・駅距離ごとに、件数・平均・中央値・Q1・Q3・最大・最小(万円)を出します。

使っているもの: PostgreSQL(16 で動作確認)/ `REGEXP_REPLACE`、`NORMALIZE`、`ROW_NUMBER`(ウィンドウ関数)、`PERCENTILE_CONT`、CTE

## 結果の例

川崎駅から10分の物件(宅地の土地と建物・中古マンション)の、築年数ごとの価格です。
全データ(約21.7万行)で実行した結果から、一部を抜き出しています。単位は万円です。

```sql
SELECT building_age, cnt, avg_man_price, median_man_price, q1_man_price, q3_man_price
FROM v_station_buildingyear_distance
WHERE cln_nearest_station_name = '川崎'
  AND cln_nearest_station_distance_min = 10
  AND NOT is_building_year_beforewar
ORDER BY building_age;
```

| 築年数 | 件数 | 平均 | 中央値 | Q1 | Q3 |
|---:|---:|---:|---:|---:|---:|
| 0 | 8 | 14,588 | 3,500 | 3,375 | 8,850 |
| 5 | 10 | 3,260 | 3,300 | 2,425 | 3,400 |
| 10 | 13 | 3,769 | 3,400 | 2,500 | 5,100 |
| 22 | 3 | 3,047 | 3,300 | 1,920 | 4,300 |
| 35 | 9 | 1,118 | 1,000 | 810 | 1,300 |

**気づいたこと**

- 築0年は、平均(14,588万円)が中央値(3,500万円)より大きく離れています。8億円(80,000万円)の取引が1件入っているためです。平均だけだと実態を見誤るので、**中央値と四分位も出す**ようにしました。
- 築20年前後の行は、川崎では件数が3件に届かず表に出ません。「3件以上」に絞っているので、**件数の少ない組み合わせは出てきません**。

## フォルダ構成

```
.
├── README.md
├── LICENSE
├── sql/
│   ├── 00_create_raw.sql      生データを取り込むテーブルを作る
│   ├── 01_clean.sql           クレンジング(kanagawa_clean を作る)
│   └── 02_view.sql            価格表の VIEW を作る
├── docs/
│   └── cleansing_rules.md     クレンジング内容の一覧
└── data/
    ├── README.md              出典・ライセンス・再現手順
    ├── sample_raw.csv         クレンジング前の1,500行
    └── sample.csv             クレンジング後の1,500行
```

## 試してみる

サンプル(1,500行)で、クレンジングと VIEW を作れます。手順は [`data/README.md`](data/README.md) にあります。

```bash
createdb kanagawa_portfolio
psql -d kanagawa_portfolio -f sql/00_create_raw.sql
psql -d kanagawa_portfolio -c "\copy public.kanagawa_raw FROM 'data/sample_raw.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')"
psql -d kanagawa_portfolio -f sql/01_clean.sql
psql -d kanagawa_portfolio -f sql/02_view.sql
```

サンプルでは VIEW は41行になります(全データでは18,546行)。
サンプルは動作確認用で、全体の傾向を表すものではありません。

## 出典・ライセンス

- 出典: [国土交通省 不動産情報ライブラリ](https://www.reinfolib.mlit.go.jp/) / [PDL1.0](https://www.digital.go.jp/resources/open_data/public_data_license_v1.0)
- 「不動産価格(取引価格・成約価格)情報の検索・ダウンロード」をもとに作成(取得時期: 2026年12月15日)
- 本リポジトリのデータは、上記を**加工して作成**したものです。
- 本リポジトリのデータは、個人で作成したものであり、**国土交通省は共催、参加、後援、協賛、監修等を一切行っていません**。
- コード・ドキュメントは MIT ライセンス、`data/` のデータは出典元の条件(PDL1.0)に従います。
- 詳しくは [`data/README.md`](data/README.md) を見てください。

不動産の購入・売却・投資の判断の根拠には、しないでください。
