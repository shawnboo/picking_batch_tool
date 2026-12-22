# 字段与指标

## 原始订单字段（17列）
| 字段 | 含义 |
|---|---|
| ordno / eorderid | 内部 / 外部订单号 |
| deldate / regdate | 应发货 / 跌单日期时间 |
| ordersource | 渠道 |
| ord_flat_type | FlatPack组成类型 |
| ord_ols_type | 整单Single/Multi类型 |
| ord_normal_ols_type | 非FlatPack部分Single/Multi类型，决定批次容量 |
| pcs | 单个订单非FlatPack件数 |
| start_aisle / end_aisle | 单个订单最近 / 最远横通道 |
| aisle_qty | 横通道范围/数，以SQL实际计算为准 |
| start_rack_no / end_rack_no | 最近 / 最远纵通道 |
| rack_no_qty | 纵通道范围/数，以SQL实际计算为准 |
| module_range | 模块范围 |

## 新增订单明细字段（9列，共26列）
| 字段 | 含义 |
|---|---|
| batch_id | 批次ID，包含运行时间与序号 |
| batch_order_count | 批次实际订单数 |
| batch_capacity | 规定容量8或16 |
| batch_status | FULL 满批 / PARTIAL 不足整批 |
| batch_start_aisle / batch_end_aisle | 批次最近/最远横通道 |
| batch_start_rack_no / batch_end_rack_no | 批次最近/最远纵通道 |
| batch_objective | 此订单所属批次目标值，同批每个订单重复记录 |

## 批次指标
批次外接矩形：起点取订单起点最小值，终点取订单终点最大值。

```
X = (批次end_aisle - 批次start_aisle + 1) × 横权重
Y = (批次end_rack_no - 批次start_rack_no + 1) × 纵权重
perimeter_index = 2 × (X + Y)
area_index = X × Y
objective_value = 所选目标对应的周长或面积指标
```
`batch_objective` 与该批次 `objective_value` 相同。**不要把订单明细的batch_objective求和**，会按批次订单数重复统计；应求和批次汇总objective_value。

这些是编号范围代理，不是真实米数或平方米。通道跳号、绕行、入口/出口和实际分配货位影响真实路线；同一配置下指标小不保证实际距离一定短。

## 运行参数
- baseline_all_groups：每个订单池按内部订单号排序，8/16单分组的基线，含尾组。
- optimized_all_groups_including_held：优化后指标，含尾组。
- improvement_pct：相对基线指标下降比例，不是工时节省比例。
- emitted_objective：只包含正式输出批次的指标总和。
- held_orders / invalid_orders：待整批尾单 / 校验异常。
- separate：额外禁止混批字段，所有选中字段值必须相同。
- seconds / starts：局部优化软时间预算 / 初始方案数。
