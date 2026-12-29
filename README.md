# 电商详情页作图 Skill

用于按商品资料制作电商详情页，包含竞品调研、首屏定稿、逐屏审核、累计长图和成品核对。

[查看完整流程图](docs/flow.png) · [下载 XMind 导图](docs/workflow.xmind) · [查看 Skill 指令](ecommerce-detail-page/SKILL.md)

## 使用

复制整个 `ecommerce-detail-page` 目录到当前项目的 `.agents/skills/` 下，确保入口文件位于 `.agents/skills/ecommerce-detail-page/SKILL.md`。也可放在个人目录 `~/.agents/skills/` 下。在 Codex 中输入以下指令。

> 使用 $ecommerce-detail-page 为我的商品制作拼多多详情页，先按参考页分析屏数，给我看逐屏大纲，等我确认再继续。

准备白底图、SKU、尺寸、三视图、商品参数及可用的竞品和排版参考。末屏固定为商品尺寸与介绍，计入总数。拼多多按本流程设为 790 px。

## 执行流程

1. A–D 分析内容、排版、商品外观及市场定位。确认平台和总屏数，默认 10 屏，长参考按有效屏数建议。
2. 确认配色和视觉方案，生成逐屏提示词。E 核查文案，操作者确认后再生图。
3. 首屏通过后统一调整一次后续提示词。每屏由 B、C、F 分别核对版式、商品和画质。从第 2 屏起同时展示当前屏与累计长图，退回只改这一屏。
4. E 对实际成品检查文字、尺寸与箭头。修正屏重新审核并经人工确认，再终审交付。

## 运行条件

主代理及子代理 A–F 统一指定 GPT-6.3 Astra 高推理强度，包括第三阶段的生图主代理和 F 画质审核。主代理调用图像工具出图，工具内部的渲染模型由工具控制。实际可用模型、工具和并发数量由运行环境决定，详细角色见[审核标准](ecommerce-detail-page/references/review.md)。

内置 Windows PowerShell 7 无损长图拼接脚本，入口和参数见 [SKILL.md](ecommerce-detail-page/SKILL.md)。每次传入同宽、正确方向、按屏号排列的单屏成品。输出使用新的 PNG 文件名。
