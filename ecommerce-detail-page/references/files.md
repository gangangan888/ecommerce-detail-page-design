# 框架与交付文件

在商品项目内按阶段、屏号和版本保存，输出用新目录或新文件名。记录每屏宽高、累计边界、来源文件及确认版本。技术检查只约束框架输出，不把坐标、色块或具体占比抄成生图限制。

## SVG

主对话设计单张独立 SVG。原生像素宽 W、高 H，viewBox 为“0 0 W H”，各屏高度之和等于 H。使用本机可用字体、内联属性、基本矢量图形、渐变或路径。每行文字用独立 text，data-box 为页面坐标系中该行预留的 x y 宽 高，四个数以空格分隔。确有意叠加才用 data-overlap="allow"。检查程序不支持外部资源、脚本、内嵌照片和样式表。仅渲染主对话自己生成的可信文件，禁止执行外来 SVG 代码。

```xml
<svg xmlns="http://www.w3.org/2000/svg" width="790" height="900" viewBox="0 0 790 900">
  <rect width="790" height="900" fill="#FFF7EB"/>
  <text x="50" y="120" data-box="40 40 710 110" font-size="52">XXXXXX</text>
  <rect x="50" y="200" width="690" height="650" rx="32" fill="#ABBCA6"/>
</svg>
```

从技能目录运行 scripts/frame.cjs。要求 Node.js 22.12+、可解析的 playwright 和 sharp，以及 Edge。已有依赖优先，其他环境可在独立工具目录安装依赖并设置 NODE_PATH。FRAME_BROWSER 可设为 chrome 或已装的 Playwright chromium。示例为三屏，尺寸按本项目替换。

```powershell
node scripts/frame.cjs D:/item/plan.svg 790 800,900,700 D:/item/check-v1 preview
# 仅在人工确认正式框架后切割
node scripts/frame.cjs D:/item/plan.svg 790 800,900,700 D:/item/frames-v1 split
```

preview 校验宽高、viewBox、文字边界、非预期重叠和切字，导出 full.png。另对照确认的 N、文字换行、字体层级、关键图形、可读性及末屏信息进行视觉复核。split 额外按边界输出 01.svg、01.png、01-context.png 等，验证每片 PNG 与整图对应行像素一致。单屏 SVG 用视口裁切，保留完整矢量源。关联图只附相邻屏局部，不计入交付尺寸。脚本失败时不得采用残缺输出。环境不支持时用等效离线渲染、检查和切割，报告尚未核实的项目。SVG 和脚本不用于商品抠图合成或替代 AI 正式画面。

## 实际成图

按“03-逐屏制作/屏号”保存每版提示词、原始图、交付图、累计长图及意见。首屏单独展示。第二屏起按屏号顺序，每屏仅取一个已确认版本加当前候选。先核实方向、图文完整性和宽度，必要时只等比调整交付尺寸，禁止拉伸、补边、加间隔或混入旧长图。Windows PowerShell 7 示例：

```powershell
./scripts/Join-Screens.ps1 -Screens @('D:/item/01-v1.png','D:/item/02-v2.png') -Width 790 -Output 'D:/item/preview-02-v2.png'
```

其他平台使用等效无损纵拼。超长图另供缩略预览和原尺寸文件，不能只凭缩略图判断文字与画质。“04-最终交付”只收录最终确认的单屏、长图与审核记录。
