# GitHub上传步骤与审批检查清单

## 0. 上传前审批
本工具来源于企业业务场景。请先确认源代码、SQL、货位映射和业务规则的权属，批准的GitHub组织及仓库可见性，相关公司的代码托管政策。默认建议组织内获准的Private仓库；GitHub私人账号的Private仓库也可能不符合公司政策。

此次整理只移除了明文账号、密码、公司主机地址和SQL头部连接注释。业务SQL仍在脚本中，因此**不能把本包称为“已经可公开发布”**。若要Public，应先由权利人审查SQL和业务逻辑；可能需要另做通用模板版。

## 1. 准备目录
解压包后，将README.md等文件所在目录作为仓库根目录。不要另把最初的未脱敏Python附件、业务CSV、Excel、公司截图、内部部署IP或包含凭据的日志放进去。

在本地修改config.local.ps1，不修改示例模板填真实密码。首次上传不包含虚拟环境、真实结果、Oracle Wallet和密钥。

## 2. 网页方式
1. 在批准的GitHub组织创建新仓库，名称建议 `order-batching-tool`，按审批选Private。
2. 若打算随后用Git推送，可先建空仓库，不勾自动README/License/.gitignore。
3. 网页Add file → Upload files，上传解压后的仓库内容，保留docs/tests/examples目录。
4. 提交前逐个看变更，确认没有凭据、真实订单或敏感截图。
5. 点开README、代码、目录核验；隐藏的.gitignore可能未被系统拖拽选中，务必检查，缺失时单独添加。
6. 限制协作者、评审权限与可见性。

## 3. Git方式
在仓库根目录：
```bash
git init
git branch -M main
git add .
git status
git diff --cached --stat
git diff --cached
# 确认无敏感内容再提交
git commit -m "Initial repository preparation: documentation and safe configuration"
git remote add origin https://github.com/YOUR_ORG/order-batching-tool.git
git push -u origin main
```
不要直接照抄YOUR_ORG，也不要把个人访问令牌嵌进remote地址。根据公司批准的认证方式使用Git凭据管理器/SSH。已有仓库或非空远端应先按实际情况克隆/合并，不用强制推送覆盖历史。

## 4. 检查忽略规则
```bash
git check-ignore -v config.local.ps1
git check-ignore -v .env
git ls-files
```
.gitignore只对未跟踪文件生效。若误加已跟踪的本地配置，可移出索引，但**仍需处理历史中的秘密**，不是删除当前文件就安全。

## 5. 如果曾提交真实密码
首先通知负责人并轮换/撤销泄露凭据，再根据GitHub官方指南处理历史、关联分支和协作者副本。不要在公开Issue中粘贴旧密码或内部主机信息；历史重写是协作风险操作，不在本包自动执行。

## 6. 许可与公开发布
没有自动添加LICENSE。只有权利人确认允许开源并决定许可后，才添加相应文件。仓库公开不等于授予开源许可，README也不应宣称MIT/GPL。

## 最终检查
- [ ] 组织/可见性与权属审批完成。
- [ ] 真实账号密码、服务器地址、订单号和截图未提交。
- [ ] SQL与货位业务规则已经审核，Public前进一步脱敏/替换。
- [ ] README与实际代码一致，默认自动写入关闭。
- [ ] .gitignore及配置示例存在，config.local.ps1未跟踪。
- [ ] requirements可安装，自检通过，演示文件为合成数据。
- [ ] 不把GitHub上传当成网站部署；不默认启用公共云运行。
