# 电商详情页设计 · V3.0 Beta

从竞品研究到可编辑的 SVG 长图，再按人工确认的首屏逐屏制作。所有画面返工由操作者决定。

[完整流程图](docs/flow.png) · [XMind 导图](docs/workflow.xmind) · [技能指令](ecommerce-detail-page/SKILL.md) · [分工与审核](ecommerce-detail-page/references/review.md) · [框架及拼接工具](ecommerce-detail-page/references/files.md)

## 安装与启动

将完整的 `ecommerce-detail-page` 目录放到 `~/.agents/skills/` 或项目的 `.agents/skills/` 下。升级时备份旧目录并整目录替换，以免保留旧版规则。重新加载后在新对话中输入：

> 使用 $ecommerce-detail-page 制作商品详情页，先让我选择运行模式。

先选经济（GPT-6.2 Sol 高）、均衡（GPT-6.3 Astra 中）或精细（GPT-6.3 Astra 高），再手动确认当前对话模型。主对话直接负责生图。模型和推理强度是目标配置，取决于宿主能力，实际渲染由图像工具控制。

## 四个阶段

1. A、C 并行完成竞品与商品分析，再由 B 分析排版框架。用户指定的参考链接必须逐条读完整，遇到登录或验证提示人工处理。
2. 依次确定平台宽度、三套色卡之一和屏数。默认 10 屏，末屏商品详情。可选先看占位版，E 策划并自查文案，人工确认正式框架后切割。只写首屏提示词。
3. 一次完成一屏。每次展示单屏，第二屏起同时展示累计长图。F 先查重复再查画质，每三屏额外看累计全图。B、C 按需提供意见。所有返工等待人工决定。
4. B、C、E 检查实际成品，人工确认后交付。F 不参加终审。

需要支持联网、图片查看、生图、文件操作和子代理的运行环境。框架工具使用 Node.js、Playwright、Sharp 和浏览器，Windows 拼接示例使用 PowerShell 7。安装和使用示例见文件操作说明。脚本只用于框架或技术处理。此仓库不包含项目素材、登录信息或模型服务。

![四阶段流程](docs/flow.png)
