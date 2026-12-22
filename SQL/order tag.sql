/*Target Server: database-host:1521/service-name
username: WMS_ORACLE_USER
password: "REPLACE_LOCALLY"
*/
WITH rack_aisle_mapping AS
( -- Pre-calculate aisle AND rack mapping for storage units, deduplicating by shortl6 2
	SELECT  shortl62
	       ,aisle
	       ,rack_no
	FROM
	(
		SELECT  shortl62
		       ,CASE WHEN rack = '612' THEN 1
		             WHEN rack BETWEEN '601' AND '610' THEN CASE
		             WHEN horcoor BETWEEN 66 AND 70 THEN 1
		             WHEN horcoor BETWEEN 56 AND 65 THEN 2
		             WHEN horcoor BETWEEN 48 AND 55 THEN 3
		             WHEN horcoor BETWEEN 40 AND 47 THEN 4
		             WHEN horcoor BETWEEN 30 AND 39 THEN 5
		             WHEN horcoor BETWEEN 20 AND 29 THEN 6
		             WHEN horcoor BETWEEN 12 AND 19 THEN 7
		             WHEN horcoor BETWEEN 4 AND 11 THEN 8
		             WHEN horcoor BETWEEN 0 AND 3 THEN 9  ELSE null END
		             WHEN rack IN ('614','613') THEN 9
		             WHEN rack BETWEEN '501' AND '516' THEN CASE
		             WHEN horcoor BETWEEN 0 AND 36 THEN 9
		             WHEN horcoor BETWEEN 37 AND 70 THEN 10  ELSE null END
		             WHEN rack BETWEEN '408' AND '411' THEN CASE
		             WHEN horcoor BETWEEN 0 AND 36 THEN 9
		             WHEN horcoor BETWEEN 37 AND 70 THEN 10  ELSE null END  ELSE NULL END AS aisle
		       ,CASE WHEN rack IN ('609','610') or (rack = '613' AND horcoor BETWEEN 324 AND 369 ) THEN 1
		             WHEN rack IN ('608','607') or (rack = '613' AND horcoor BETWEEN 228 AND 323 ) or (rack = '612' AND horcoor BETWEEN 359 AND 448 ) THEN 2
		             WHEN rack IN ('606','605') or (rack = '613' AND horcoor BETWEEN 135 AND 227 ) or (rack = '612' AND horcoor BETWEEN 221 AND 358 ) THEN 3
		             WHEN rack IN ('604','603') or (rack = '613' AND horcoor BETWEEN 046 AND 134 ) or (rack = '612' AND horcoor BETWEEN 064 AND 220 ) THEN 4
		             WHEN rack IN ('602','601','614') or (rack = '613' AND horcoor BETWEEN 001 AND 045 ) or (rack = '612' AND horcoor BETWEEN 001 AND 063 ) THEN 5
		             WHEN rack IN ('516','515') THEN 6
		             WHEN rack IN ('514','513') THEN 7
		             WHEN rack IN ('512','511') THEN 8
		             WHEN rack IN ('510','509') THEN 9
		             WHEN rack IN ('508','507') THEN 10
		             WHEN rack IN ('506','505') THEN 11
		             WHEN rack IN ('504','503') THEN 12
		             WHEN rack IN ('502','501') THEN 13
		             WHEN rack IN ('411','410') THEN 14
		             WHEN rack IN ('409','408') THEN 15
		             WHEN rack IN ('407','406') THEN 16
		             WHEN rack IN ('405','404') THEN 17
		             WHEN rack IN ('403','402') THEN 18  ELSE null END                    AS rack_no
		       ,ROW_NUMBER() OVER(PARTITION BY shortl62 ORDER BY  ecarrno)                AS rn
		FROM ast085.G08T1
		WHERE carrstat = 6
		AND carrtype <> 6
		AND mha IN ('24PA', '25PA', '26PA', '24PF', '26PF') 
	)
	WHERE rn = 1 
), order_base AS
( -- Consolidate order header AND line details, calculating order-level metrics USING window function s
	SELECT  a.ordno
	       ,a.eorderid
	       ,a.deldate
	       ,a.regdate
	       ,b.shortl62
	       ,b.reqquant
	       ,b.mha
	       ,CASE WHEN c.idvalue LIKE '%549%' THEN 'DTC'
	             WHEN c.idvalue LIKE '%618%' THEN 'TMALL'
	             WHEN c.idvalue LIKE '%1228%' THEN 'JD'
	             WHEN c.idvalue LIKE '%1365%' THEN 'DY'  ELSE 'STO' END                                              AS ordersource -- Window functions to determine order types
	       ,COUNT(*) OVER(PARTITION BY a.ordno)                                                                      AS total_lines
	       ,SUM(CASE WHEN b.mha IN ('26PF','24PF') THEN 1 ELSE 0 END) OVER(PARTITION BY a.ordno)                     AS flatpack_lines
	       ,COUNT(DISTINCT b.shortl62) OVER(PARTITION BY a.ordno)                                                    AS total_ols
	       ,COUNT(DISTINCT CASE WHEN b.mha IN ('26PA','25PA','24PA') THEN b.shortl62 END) OVER(PARTITION BY a.ordno) AS normal_ols
	FROM ast085.O04T1 a
	JOIN ast085.O08T1 b
	ON a.shorto04 = b.shorto04
	JOIN ast085.ASTRO_VIEW_TBL_OEPARTY c
	ON a.shorto04 = c.sysshort
	WHERE a.ordstat = 1
	AND a.ordtype = 12
	AND a.deladr LIKE '%1314%'
	AND c.roletype = '508' /* -- Optional filters
	FROM original SQL: -- AND trunc(a.deldate) + @('D-1 1', #NUM[1]'0') = TRUNC(SYSDATE+8/24) + @('D+1 1', #NUM[1]'0')

	-- AND a.regdate BETWEEN @('drop_from_datetime', #DATETIME) AND @('drop_to_datetime', #DATETIME)
	-- AND a.eorderid IN ()
	-- AND (c.idvalue LIKE '%618%' or c.idvalue LIKE '%1228%' or c.idvalue LIKE '%1365%')
 */
)
SELECT  ordno
       ,eorderid
       ,deldate
       ,regdate
       ,ordersource
-- Classify Order Types
       ,CASE WHEN flatpack_lines = 0 THEN 'Normal Order'
             WHEN flatpack_lines = total_lines THEN 'Pure Flatpack Order'  ELSE 'Mixed Order' END AS ord_flat_type
       ,CASE WHEN total_ols = 1 THEN 'Single OL Order'  ELSE 'Multi OLs Order' END                AS ord_ols_type
       ,CASE WHEN normal_ols = 1 THEN 'Single OL Order'  ELSE 'Multi OLs Order' END               AS ord_normal_ols_type
-- Aggregated metrics for normal lines
       ,SUM(reqquant)                                                                             AS pcs
       ,MIN(aisle)                                                                                AS start_aisle
       ,MAX(aisle)                                                                                AS end_aisle
       ,MAX(aisle) - MIN(aisle) + 1                                                               AS aisle_qty
       ,MIN(rack_no)                                                                              AS start_rack_no
       ,MAX(rack_no)                                                                              AS end_rack_no
       ,MAX(rack_no) - MIN(rack_no) + 1                                                           AS rack_no_qty
-- Simplified module range logic
       ,CASE WHEN MAX(rack_no) <= 5 THEN 'M6'
             WHEN MIN(rack_no) > 13 THEN 'M4'
             WHEN MIN(rack_no) >= 6 AND MAX(rack_no) <= 13 THEN 'M5'
             WHEN MIN(rack_no) <= 5 AND MAX(rack_no) <= 13 THEN 'M5~M6'
             WHEN MIN(rack_no) <= 5 AND MAX(rack_no) > 13 THEN 'M4_M6'
             WHEN MIN(rack_no) >= 6 AND MAX(rack_no) > 13 THEN 'M4_M5'  ELSE NULL END             AS module_range
FROM order_base a
LEFT JOIN rack_aisle_mapping b
ON a.shortl62 = b.shortl62
WHERE a.mha IN ('26PA', '25PA', '24PA')
GROUP BY  ordno
         ,eorderid
         ,deldate
         ,regdate
         ,ordersource
         ,flatpack_lines
         ,total_lines
         ,total_ols
         ,normal_ols