# Third-Party Notices

本工程为个人自用的前端重构实现，参考并致谢以下开源项目：

## YuanLinStudio/CaiyunWeather

- Repository: https://github.com/YuanLinStudio/CaiyunWeather
- License: MIT
- Usage: 参考其 Swift Package 中的彩云 v2.5 数据模型定义（实况、分钟降水、逐小时、逐日、预警、生活指数）。

## weaming/caiyun-go

- Repository: https://github.com/weaming/caiyun-go
- License: MIT
- Usage: 参考其 `client.go` 中通过 `h5.caiyunapp.com` 取 `ticket` Cookie 并经 `/api/` 同源网关访问彩云 v2.5 接口的链路实现。

## 数据来源

天气数据由彩云天气（ColorfulClouds）公开 H5 页面使用的官方接口提供，仅用于个人自用客户端，不提供任何商业分发。