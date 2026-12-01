#!/usr/bin/env python3
"""从 project.yml 生成一份「解开 widget 注释」的临时 spec。

1.1 把 DeeplogWidget target 整块注释成了 `# [1.1 disabled]`，
这里把它还原成真配置，并补上两件 1.1 当时一起摘掉的东西：
  - App target 对 widget 的依赖（embed）——否则扩展不会被打进 PlugIns
  - scheme 的 build targets —— 否则 -scheme DeeplogApp 不会编译扩展

同时把工程名改成 DeeplogWidgetPreview：
生成的临时工程要落在仓库根目录（`info.path` 等路径是相对 spec 所在目录解析的，
换个输出目录会找不到 Info.plist），换个名字才不会覆盖正式的 Deeplog.xcodeproj。

只写临时文件，不动 project.yml 本身。

用法：patch_widget_spec.py project.yml .widget-preview.yml
"""
import sys

SRC, DST = sys.argv[1], sys.argv[2]
MARKER = "# [1.1 disabled]"

lines = open(SRC, encoding="utf-8").read().split("\n")
restored = []
for line in lines:
    if line.startswith(MARKER):
        rest = line[len(MARKER):]
        restored.append(rest[1:] if rest.startswith(" ") else rest)
    else:
        restored.append(line)
text = "\n".join(restored)

if "\n  DeeplogWidget:\n" not in text:
    sys.exit(f"ERROR: 还原后没有 DeeplogWidget target —— {SRC} 的注释格式变了？")

# 0) 换个工程名，避免覆盖正式的 Deeplog.xcodeproj
if not text.startswith("name: Deeplog\n"):
    sys.exit("ERROR: 首行不是 name: Deeplog —— project.yml 结构变了？")
text = "name: DeeplogWidgetPreview\n" + text[len("name: Deeplog\n"):]

# 1) App target 的 dependencies 里补 widget
targets_at = text.index("\ntargets:\n")
app_at = text.index("\n  DeeplogApp:\n", targets_at)
dep_at = text.index("\n    dependencies:\n", app_at) + len("\n    dependencies:\n")
widget_dep = "      - target: DeeplogWidget\n        embed: true\n"
text = text[:dep_at] + widget_dep + text[dep_at:]

# 2) scheme 的 build targets 里补 widget
scheme_needle = "      targets:\n        DeeplogApp: all"
if scheme_needle not in text:
    sys.exit("ERROR: 没找到 scheme 的 build targets —— project.yml 结构变了？")
text = text.replace(
    scheme_needle,
    scheme_needle + "\n        DeeplogWidget: all",
    1,
)

open(DST, "w", encoding="utf-8").write(text)
print(f"wrote {DST}")
