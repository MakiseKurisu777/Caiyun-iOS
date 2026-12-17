# Caiyun-iOS

彩云天气 iOS 客户端的 SwiftUI 前端重构版：不修改官方 App 二进制，而是用全新的 SwiftUI 界面直接调用彩云天气 App 同源接口（wrapper v2.7 综合天气 + realtime、starplucker v3 预警与地理搜索），构建未签名 IPA 供自签安装。

## 功能

- 界面：参考 iOS 官方天气 App 的卡片化设计，动态天空色调背景、自适应深浅色强调色与卡片层级、统一 24pt 卡片圆角与按压反馈，修复 AQI 色带比例与图表可访问性等 UI 细节；自绘 Apple 风格矢量天气图标（逐小时按夜间时段切换日月）与应用图标
- 实况：温度、体感、天气现象、湿度、云量、风速风向、气压、能见度、紫外线、舒适度、降水强度；顶部实况卡片可自定义显示指标，点击任意指标或“完整实况与今日详情”进入实况详情页
- 顶部展示详细地址（优先系统逆地理编码到区县/街道，失败回退彩云地理接口）
- 日出日落卡片：今日日出/日落时间、日照时长与进度条，详情页展示未来 15 天日出日落与日照时长
- 未来 2 小时分钟级降水可拖动曲线与详情页（各时段降水概率、峰值与任意分钟读数）
- 逐小时温度曲线（可横向滑动查看 48 小时，曲线与横轴随手指平移、气泡跟随手指；点击任意小时；自定义展示字段）、联动小时列与详情页（120 小时内温度/降水/风速/湿度/气压/能见度/云量/AQI 多指标曲线）
- 温度趋势双曲线默认 7 天，可横向滑动或一键展开至 15 天，按住查看当日最高最低
- 7 天 / 15 天逐日预报（默认 7 天，可展开 15 天；行摘要可自定义；今天的温度条用白点标出当前温度；点击进入逐日详情页）
- 空气质量（国标/美标 AQI、六项污染物、可拖动 24 小时趋势与空气质量详情页）
- 气象预警：多条预警时单卡自动轮播（可滑动、圆点指示），点击进入预警详情页
- 生活指数（紫外线、穿衣、舒适度、感冒、洗车）与各指数详情页
- 设置：温度/风速/气压/能见度/降水单位、浅色/深色/跟随系统外观、首页模块显隐与拖动排序、实况指标/逐小时字段/逐日字段自定义、逐小时详情默认指标
- 城市管理：独立全屏“切换地址”界面，含返回按钮、搜索框、当前位置与精确地址、我的城市、最近记录（自动保存最近搜索过的地点，可一键清除）、搜索添加（城市优先、地点分组、去重）、切换、左滑重命名/删除、编辑模式拖动排序；长按左上角列表按钮可快速切换已保存城市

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

- 当前：`1.6.0`（build `9`），见 `BuildSettings.xcconfig`。
- 规则：修复 +1 第三位，新功能 +1 第二位，build 号每次 +1。

## 许可

本工程代码使用 MIT 许可，第三方署名见 `THIRD_PARTY_NOTICES.md`。