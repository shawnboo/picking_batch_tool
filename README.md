# 空间优化拣货组单工具

基于 Python 和 Streamlit 的交互式订单组单工具：读取 Oracle SQL 或上传查询结果，根据非 FlatPack 货物的位置范围进行组单，导出 Excel，并可选替换写入 Oracle 结果表。

> **上传前必读**：这是从用户提供的最终版整理的**仓库安全配置版**。已移除真实账号、密码、服务器地址；保留业务 SQL，因此**仍可能包含公司业务知识和内部表结构**。默认建议使用经公司批准的 Private 仓库，不代表 Private 仓库可以免审批。未获权利人批准，不应公开发布。

## 功能
- Multi OLs 每批最多 8 单、Single OL 每批最多 16 单，两类不混批；默认不足整批留待下轮。
- 渠道、FlatPack 类型、模块筛选；deldate/regdate 和指定 ordno/eorderid 支持“包含/排除”。
- 可选择加权周长或加权面积范围指标；多起点贪心和批次间交换，不保证全局最优或真实行走距离最短。
- Excel 含订单明细、批次汇总、尾单、异常、未匹配ID及运行参数。
- 可选 Oracle 结果替换：结构校验 → 加锁 → DELETE → 批量 INSERT → 行数核验 → COMMIT；失败尝试回滚。

## 与原附件的差异
| 项目 | 原本地版本 | 本仓库整理版 |
|---|---|---|
| 数据库凭据 | 明文默认值 | 环境变量或网页输入，无真实默认密码 |
| 公司服务器地址 | 内置 | 环境变量或网页输入 |
| 写入目标 | 固定账户及schema | 环境变量配置；标识符校验 |
| 自动数据库写入 | 默认勾选 | **默认关闭**，需明确启用 |
| SQL业务逻辑、筛选、组单、Excel | 原功能 | 保留；仅去掉SQL头部连接注释 |

## 环境与安装
建议 Python 3.12；代码要求 3.10+。依赖范围继承附件，不宣称是最新版本。Windows PowerShell：

```powershell
py -3.12 -m venv .venv
& ".\.venv\Scripts\python.exe" -m pip install -r requirements.txt
& ".\.venv\Scripts\python.exe" -m pip check
```

## 不连接数据库的快速演示
```powershell
& ".\.venv\Scripts\python.exe" -m streamlit run picking_batch_tool.py --server.address=127.0.0.1 --server.port=18502 --server.headless=true -- --web-ui
```
浏览器打开 `http://127.0.0.1:18502`，选择上传 CSV，用 `examples/synthetic_orders.csv`。保持自动写入关闭，然后筛选、组单、下载Excel。

也可双击唯一Python脚本；需正确的 .py 文件关联，会进入本机动态端口启动器并自动检查依赖。不应通过双击方式提供固定端口局域网服务。

## 数据库配置
复制配置模板并只在本地填入真实信息：
```powershell
Copy-Item config.example.ps1 config.local.ps1
notepad config.local.ps1
. .\config.local.ps1
```
在同一个PowerShell窗口启动应用。程序不自动读取此配置文件，也不读取 `.env`；它只读取当前进程继承的环境变量。详细参数见 [配置说明](docs/CONFIGURATION.md)。不要在网页中更改查询DSN后，假定固定写入连接也自动改变：两者分别配置。

## 测试
```powershell
& ".\.venv\Scripts\python.exe" picking_batch_tool.py --self-test
& ".\.venv\Scripts\python.exe" -m unittest discover -s tests -v
```
自检和单元测试不连接数据库；不能替代真实网络、表权限与浏览器验收。

## 文档
- [操作指南](docs/USER_GUIDE.md)
- [配置参数](docs/CONFIGURATION.md)
- [本机与局域网部署](docs/DEPLOYMENT.md)
- [数据库写入约束](docs/DATABASE.md)
- [指标与字段解释](docs/DATA_DICTIONARY.md)
- [上传GitHub步骤与检查清单](docs/GITHUB_UPLOAD.md)
- [安全策略](SECURITY.md)、[贡献约定](CONTRIBUTING.md)、[权利与许可待审说明](RIGHTS_NOTICE.md)

## 当前限制
没有网站用户认证；HTTP局域网示例不提供传输加密；多用户会共享同一结果表并可能相互覆盖。真正的 GLOBAL TEMPORARY TABLE 不支持跨会话持久结果，因此被拒绝。生产部署需IT批准、认证/HTTPS、最小权限及并发发布策略。

## 许可
本整理包**未添加开源许可证**。请先确认公司SQL、源码和业务规则的发布权及许可选择；不要未经授权添加MIT/GPL等许可。见 RIGHTS_NOTICE.md。

## 工具预览及业务说明

这个工具并不能开箱即用，需要用户根据仓库的实际情况进行适配后方可使用。

希望给大家提供一个做优化工具的思路。

- 登录连接数据库即可查询带组订单
  
  需用户自行编写SQL，参考`./SQL/order tag.sql`,
  
  该SQL筛选了所有待组单订单，并根据仓库货架、库位、通道等物理情况，以及每一个订单所需货物在库房中的位置，对每个订单的拣货范围进行了框定(打标签:在哪个模块、哪条通道、哪条捷径之间等等)
  
  这是组单的基础！
  
![首页 登录查询](./工具预览/首页登录即查.png)

- 框定组单范围
  
  有时，并非所有在订单池中的订单都要参与此次组单（当然是参与组单的订单量越大越好），
  
  比如说，当前业务需要将某一渠道的订单优先拣货出库，那就必须框定这些订单，否则就会拖慢此任务进度；或者，需要排除某些订单，无论是按照时间还是按照订单明细......
  
  这是业务需求！
  
![框定待组单范围](./工具预览/框定待组单范围.png)

- 设置组单规则
  
  主要的组单逻辑，已经在工具中写死（区域近似甚至相同的订单会被组在一起，贪心算法，详见`./doc/缩短拣货距离（组单逻辑）.pptx`）
  
  这里为用户提供了其他选项，比如说，尾单如何处理，是先不参与组单（等有更多的订单进入，与新订单一起按照组单逻辑组单），还是直接完成组单（即便不满一车）
  
  这要与业务情景匹配，现场掌握节奏（看活儿是不是接的上）
  
![优化与尾单规则](./工具预览/优化与尾单规则.png)

- 组单结果写入
  
  组单结果写入数据库的临时表，而非Excel导出，进而可实现更多系统化操作
  
  需用户在指定数据库schema中建立临时表，每次组单结果的写入前都会删除历史组单结果
  
![组单结果展示(写入数据库](./工具预览/组单结果展示(写入数据库).png)
