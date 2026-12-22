# Oracle 写入约束

查询仍使用嵌入业务SQL；写入目标单独通过环境变量配置。业务SQL未改写成通用仓库，直接使用需要相同或兼容的WMS表结构。

## 目标表
写入内容是“订单明细”全部26列，见 DATA_DICTIONARY.md。应用不自动建表、不自动修改表结构；这里不擅自生成生产DDL。请让DBA核验列名、类型、字符长度、数值精度及额外必填列。

必须是可跨会话保存结果的普通表；Oracle GLOBAL TEMPORARY TABLE 会被拒绝，因为会话/事务数据不适合此工具共享持久结果。

## 事务
1. 获取表及列元数据；检查列存在、额外必填列、数据类型与数值精度。
2. 对指定目标表申请 EXCLUSIVE NOWAIT 锁。
3. DELETE 全表旧数据。
4. 每1000行批量INSERT；值用绑定变量，表名经过限制校验。
5. COUNT核验后COMMIT；失败尝试ROLLBACK。

不使用 TRUNCATE，避免DDL提交破坏回滚口径。具体DELETE/INSERT权限及加锁要求由DBA以最小权限配置；不要为方便授DBA或任意表权限。schema不同于登录用户时要另行确认授权。

没有 WHERE 的全表替换是当前既定功能。空订单明细也会清空；多用户最后一次成功写入覆盖之前内容。提交时断线可能导致结果不确定，应先核对，不盲目重复发布。

## 类型
支持常用VARCHAR2/NVARCHAR2/CHAR/NCHAR/CLOB/NCLOB、NUMBER/FLOAT/BINARY_FLOAT/BINARY_DOUBLE、DATE/TIMESTAMP类。实现对不支持类型报错；DATE含毫秒会拒绝，含时区的输入也会拒绝。具体高级TIMESTAMP类型兼容性应在测试库验证，不能仅凭类型名称认为生产可用。

运行前先在非生产表验收成功替换、空结果、插入失败、回滚、并发锁冲突、提交断线后的核验流程。
