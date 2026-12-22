# 部署说明

## 本机
预装 requirements.txt 后：
```powershell
& ".\.venv\Scripts\python.exe" -m streamlit run picking_batch_tool.py --server.address=127.0.0.1 --server.port=18502 --server.headless=true -- --web-ui
```
`-- --web-ui` 是本脚本跳过双击启动器的参数，不能遗漏。本机浏览器 `http://127.0.0.1:18502`。

## 获准的可信局域网
```powershell
& ".\.venv\Scripts\python.exe" -m streamlit run picking_batch_tool.py --server.address=0.0.0.0 --server.port=18502 --server.headless=true --browser.gatherUsageStats=false --server.fileWatcherType=none -- --web-ui
```
客户端访问 `http://服务器实际IP:18502`，不是0.0.0.0，也不是客户端自己的127.0.0.1。

确认服务器IP：`ipconfig`。Windows监听：
```powershell
Get-NetTCPConnection -LocalPort 18502 -State Listen
```
管理员PowerShell仅允许实际可信网段（下列是示例，必须修改为实际网络）：
```powershell
New-NetFirewallRule -Name PickingBatcherLAN18502 -Direction Inbound -Action Allow -Protocol TCP -LocalPort 18502 -RemoteAddress "192.168.1.0/24" -Profile Private
```
客户端：`Test-NetConnection -ComputerName 服务器实际IP -Port 18502`。

不要关闭整个防火墙；不要做公网端口映射。服务器要持续开机、不睡眠；可在路由器保留IP。数据库连接与运算都发生在服务器，不是在访问端。

## 长期在线（Windows任务计划）
使用“创建任务”：程序为虚拟环境python.exe的完整路径；参数为 `-m streamlit run "应用完整路径" --server.address=0.0.0.0 --server.port=18502 --server.headless=true -- --web-ui`；起始于为仓库目录。
设置启动触发、失败恢复、不启动新实例，先停止手工实例避免端口冲突。必须在该运行账户进程环境配置凭据；本地PowerShell变量不会自动进入另一个计划任务账户。无需为应用授管理员权限。

## 企业及VPN
由IT设置批准的主机、路由、来源网段、认证和HTTPS。VPN连接成功不代表指定端口必然可达。应用目前没有网站认证，勿直接暴露到公网；代理必须支持WebSocket。不要把GitHub上传等同于部署网站。

不附自动云部署或GitHub Actions，以免未经审批把业务SQL带到额外运行环境。
