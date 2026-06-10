# 埋点需求表

项目目标：支持 AI 视频增强功能的日常监控、漏斗分析、会员转化分析和异常排查。

| 事件名 | 触发时机 | 关键属性 | 用途 |
| --- | --- | --- | --- |
| app_open | App 启动进入首页 | user_id, event_time, app_version, region, device_os | DAU、新增、留存 |
| video_import | 用户导入视频 | session_id, source_screen, video_duration_bucket | 判断编辑意图 |
| feature_select | 用户选择功能 | feature_id, feature_name, is_ai_feature | 功能渗透与偏好 |
| ai_preview_start | 点击生成 AI 预览 | feature_id, queue_status | AI 使用漏斗起点 |
| ai_preview_success | AI 预览生成成功 | feature_id, generation_seconds, result | 判断生成稳定性 |
| ai_preview_fail | AI 预览失败 | feature_id, error_code, generation_seconds | 技术风险排查 |
| export_click | 点击导出 | feature_id, export_quality | 判断完成意图 |
| export_success | 导出成功 | feature_id, export_quality, render_seconds | 核心价值闭环 |
| export_fail | 导出失败 | feature_id, error_code | 导出稳定性监控 |
| paywall_view | 会员页曝光 | source_screen, feature_id, paywall_variant | 商业化触点分析 |
| subscribe_success | 订阅成功 | plan_type, amount, source_event_id | 会员转化和收入分析 |

埋点质量要求：

- 所有事件必须携带 user_id、event_time、event_date、session_id、app_version。
- AI 功能相关事件必须携带 feature_id，否则无法做功能级分析。
- paywall_view 必须携带 source_screen，否则无法判断哪个商业化触点更有效。
- fail 类事件必须携带 error_code 或 event_value，否则异常只能发现，不能定位。
