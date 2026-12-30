# Zest

Zest 是个人自用的 iOS 漫画阅读客户端，基于开源项目 [PicaX](https://github.com/youshen2/PicaX)（作者 youshen2）改造，仅供自己使用，不对外分发。

## 漫画源

- PicACG
- JMComic
- 绅士漫画

## 自用改造

- 主页改为书架：本地收藏与各平台收藏聚合三列网格，顶部按源筛选
- 底栏精简为书架 / 发现 / 设置，分类并入发现页切换
- 繁体转简体全部显示（设置 → 显示可关），日文标题保持原样
- 下载直接存入文件 App 可见目录，支持断点续传，导出按章节分文件夹
- 历史 / 已下载 / 阅读时长与各自设置合并，漫画源设置并入平台账号页
- 备份导出为 `.zest`，兼容导入旧 `.picax` 备份
- 藏起用不上的入口（稍后再读、追更、Watch 互联、关键词屏蔽、网络与代理），代码与数据保留
- JMComic 签到会话过期自动重登重试

## 构建与安装

通过 GitHub Actions 云端构建未签名 IPA（`muse-build` 分支），用 SideStore 等工具自行签名安装，免费账号约 7 天续签一次。发行版在 [Releases](https://github.com/killerorange/Zest/releases)。

## 出处与协议

本项目是 [youshen2/PicaX](https://github.com/youshen2/PicaX) 的 Fork，感谢原作者。遵循 [MPL-2.0](LICENSE) 协议。
