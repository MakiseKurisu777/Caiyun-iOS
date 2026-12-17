# Caiyun-iOS

彩云天气 iOS 客户端的 SwiftUI 前端重构版：不修改官方 App 二进制，而是用全新的 SwiftUI 界面直接调用彩云天气 App 同源接口（wrapper v2.7 综合天气 + realtime、starplucker v3 预警与地理搜索），构建未签名 IPA 供自签安装。

## 功能

- 实况：温度、体感、天气现象、最高/最低温、湿度、风速风向、气压、能见度、紫外线
- 未来 2 小时分钟级降水曲线与各时段降水概率
- 24 小时逐小时温度曲线与可横滑的逐小时预报，支持“趋势与详情”页：48 小时内温度、降水、风速、湿度、AQI 曲线，可拖动读数并切换单位
- 15 天温度趋势双曲线（可拖动查看任意一天高低温）
- 15 天逐日预报（高低温区间条、可展开详情：降水、湿度、风、AQI、日出日落）
- 空气质量（国标 AQI、美标 AQI、六项污染物、24 小时 AQI 趋势）
- 气象预警卡片
- 生活指数（紫外线、穿衣、舒适度、感冒、洗车）
- 设置：温度/风速/气压/能见度单位、浅色/深色/跟随系统外观、首页模块显隐与拖动排序
- 城市管理：统一搜索与列表面板，当前位置、城市搜索（城市优先、地点分组、去重）、切换、左滑重命名/删除、编辑模式拖动排序

## 数据链路

1. `GET https://wrapper.cyapi.cn/v2.7/<token>/<lon>,<lat>/weather?granu=minutely,hourly,daily&alert=true&unit=metric:v2&dailysteps=16&hourlysteps=120&lang=zh_CN` 获取综合天气（不含 realtime）。
2. `GET https://wrapper.cyapi.cn/v2.7/<token>/<lon>,<lat>/realtime` 获取实况，本地与第 1 步结果合并。
3. `GET https://starplucker.cyapi.cn/v3/alert/location?latitude=&longitude=&alert_source=all` 获取本地气象预警；`/v3/geo/reverse` 与 `/v3/geo/place_search` 负责城市名解析与地点搜索。
4. 请求头模拟官方 Android 客户端（`User-Agent: weather/7.65.0 ...`、持久 Device-Id、`App-Name: weather`），token 为公开的客户端常量，不包含任何账号凭据。

设计思路参考 [weaming/caiyun-go](https://github.com/weaming/caiyun-go) 与 [YuanLinStudio/CaiyunWeather](https://github.com/YuanLinStudio/CaiyunWeather)，详见 `THIRD_PARTY_NOTICES.md`。

## 构建

GitHub Actions 在 `xcode-27` runner 上使用 Xcode 27.2 执行 `Scripts/build-ipa.sh`，产出 `Caiyun-<version>-build<n>-unsigned.ipa` 并发布到 Release。

本地手动构建（需 macOS + Xcode 16 及以上）：

```bash
bash Scripts/build-ipa.sh
```

## 版本号

- 当前：`1.2.0`（build `4`），见 `BuildSettings.xcconfig`。
- 规则：修复 +1 第三位，新功能 +1 第二位，build 号每次 +1。

## 许可

本工程代码使用 MIT 许可，第三方署名见 `THIRD_PARTY_NOTICES.md`。