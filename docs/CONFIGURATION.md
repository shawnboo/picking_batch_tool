# 配置说明

仓库版不包含真实账号、密码或公司主机地址。

| 环境变量 | 用途 | 默认/回退 |
|---|---|---|
| WMS_ORACLE_DSN | 查询连接，host:port/service | 空；可在网页输入 |
| WMS_ORACLE_USER | 查询用户名 | 空；可在网页输入 |
| WMS_ORACLE_PASSWORD | 查询密码 | 空；可在网页输入 |
| WMS_BATCH_WRITE_DSN | 写入连接 | 回退 WMS_ORACLE_DSN |
| WMS_BATCH_WRITE_USER | 写入登录账户 | 回退 WMS_ORACLE_USER |
| WMS_BATCH_WRITE_OWNER | 目标schema | 回退写入账户；转换为大写 |
| WMS_BATCH_WRITE_TABLE | 目标表 | ORDER_BATCH_DATA；转换为大写 |
| WMS_BATCH_WRITE_PASSWORD | 写入密码 | 空；可在网页输入，不回退查询密码 |

目标schema/table只接受简单大写Oracle标识符，字母开头，允许数字、下划线、$、#，最长128字符，不支持双引号大小写混合名称。写入用户与目标schema可以不同，但必须具备相应权限。配置在进程启动时读取，修改配置后重启应用。

## Windows
复制 `config.example.ps1` 到 `config.local.ps1`，填真实信息，在启动窗口执行 `. .\config.local.ps1`，随后启动应用。环境变量只对当前PowerShell及子进程生效；双击启动的进程不一定继承该窗口配置。

## Linux/macOS
```bash
export WMS_ORACLE_DSN='database-host:1521/service-name'
export WMS_ORACLE_USER='QUERY_USER'
# 用获准的秘密管理方式设置密码，避免写入版本控制或命令历史。
python -m streamlit run picking_batch_tool.py --server.address=127.0.0.1 --server.port=18502 --server.headless=true -- --web-ui
```

## 注意
- `.gitignore` 能防止未跟踪文件被默认加入，但不能移除已经提交的历史。
- `config.example.ps1` 的 REPLACE_LOCALLY 只是占位符，不是有效密码，不要直接连库。
- 程序没有 dotenv 加载器，改写 `.env` 不会自动生效。
- Thick 的客户端目录在服务器网页中填写。应用进程要统一驱动模式，切换后重启。
- 环境变量只避免源码硬编码，并非完整秘密管理系统；服务器管理员和运行账户可能读取相关信息。
