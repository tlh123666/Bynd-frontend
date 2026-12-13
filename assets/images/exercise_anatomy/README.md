# 动作示意图片

动作图片由 BYND 后端的 `GET /exercise-catalog/{exerciseId}/image` 接口按需提供，目录接口通过 `iconUrl` 返回图片地址。可用变体为 `thumbnail`、`still-hd` 和 `motion-hd`。

前端不再打包动作图片；无图片地址、未登录或图片请求失败时显示通用训练图标。此处的 `exercise_anatomy_assets.dart` 只保留动作说明文案，不包含图片资源映射。
