# 链记的 iOS 分享与小组件

`Runner.xcodeproj` 已包含并嵌入 `LianjiShareExtension` 和 `WeekendWidget`，日常开发打开 `Runner.xcworkspace` 即可。两个扩展和 Runner 使用同一个 App Group `group.com.nightelf.365till`。真机安装前需要确认三个 Bundle ID 的描述文件均已包含该 App Group。新增组件的 Bundle ID 为 `com.nightelf.linkee.weekend`。

## 数据与入口

- 分享面板在原应用内显示结果。图片先复制到 App Group 的 `shared/`，再将暂存记录原子写入 `weekend-inbox.json`。文件写入失败时保留原队列并显示重试。
- Flutter 启动和回前台时通过 `WeekendNative.pending()` 读取队列。按事件 ID 幂等入库，持久化后再调用 `ack(id)`。同一原链再次分享时只保留定位事件，保留 URL 参数和片段。
- 主应用调用 `sync` 更新已存 URL 摘要和计数。WidgetKit 只读 `weekend-widget.json`，开启封面后才包含缩略图。跨日卡数由缓存估计，点击 `lianji://weekend` 时应用重新核算今天的数据。
- 旧的 `pending_share_payload` 仍由原来的审核入口消费，与周末来信的暂存队列相互隔离。

## 检查

`RunnerTests/WeekendInboxTests.swift` 在临时目录中测试并发暂存、重启后读取、重复定位、失败保护、封面隐私和每日切换。系统联调时，先在 Safari 连续分享两个不同 URL 再重复第一个，检查数量保持为两条。然后分享照片并确认能在收藏中回看。将「周末来信」添加到桌面，分别在开启和关闭封面后检查显示，再点组件验证今日未完成和已完成两种去向。组件实际刷新时间由系统决定。
