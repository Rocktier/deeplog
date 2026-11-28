// Deeplog 设计稿 v0.1 — Home + 全屏计时页（glacier / sage 双配色）
// 运行：openpencil eval --stdin < docs/design/draft-01-home-timer.js
// 依赖：OpenPencil 正在运行，且当前活动文档为空画布

const W = 393, H = 852; // iPhone 15 Pro 逻辑分辨率

const palettes = {
  glacier: {
    bg:   { r: 0.078, g: 0.078, b: 0.078 }, // 深炭黑
    accent: { r: 0.62, g: 0.83, b: 0.95 },  // 冰蓝
    fg:   { r: 1, g: 1, b: 1 },
    buttonText: { r: 0.078, g: 0.078, b: 0.078 },
    name: "Glacier",
  },
  sage: {
    bg:   { r: 0.96, g: 0.95, b: 0.92 },   // 暖米白
    accent: { r: 0.55, g: 0.68, b: 0.55 }, // 鼠尾草绿
    fg:   { r: 0.15, g: 0.15, b: 0.15 },
    buttonText: { r: 1, g: 1, b: 1 },
    name: "Sage",
  },
};

// 字体一次性加载
for (const style of ["Regular", "Medium", "SemiBold"]) {
  await figma.loadFontAsync({ family: "Inter", style });
}
const F = (style) => ({ family: "Inter", style });

// 清理：清空当前页，保证脚本可重复运行
for (const n of [...figma.currentPage.children]) n.remove();

figma.currentPage.name = "Home + Timer";

function solid(c, opacity = 1) {
  return { type: "SOLID", color: c, opacity };
}

function text(parent, str, size, style, color, x, y, opts = {}) {
  const t = figma.createText();
  t.fontName = F(style);
  t.characters = str;
  t.fontSize = size;
  t.fills = [solid(color, opts.opacity ?? 1)];
  if (opts.letterSpacing) t.letterSpacing = { value: opts.letterSpacing, unit: "PIXELS" };
  if (opts.align) t.textAlignHorizontal = opts.align;
  t.textAutoResize = "WIDTH_AND_HEIGHT";
  parent.appendChild(t);
  if (opts.centerIn !== undefined) {
    t.x = opts.centerIn - t.width / 2;
    t.y = y;
  } else {
    t.x = x; t.y = y;
  }
  return t;
}

function pill(parent, x, y, w, h, fill, radius) {
  const r = figma.createRectangle();
  r.resize(w, h);
  r.cornerRadius = radius;
  r.fills = fill ? [fill] : [];
  parent.appendChild(r);
  r.x = x; r.y = y;
  return r;
}

function ring(parent, cx, cy, size, accent, fg, ratio, trackOpacity) {
  // 轨道：细描边圆
  const track = figma.createEllipse();
  track.resize(size, size);
  track.fills = [];
  track.strokes = [solid(accent, trackOpacity)];
  track.strokeWeight = 12;
  parent.appendChild(track);
  track.x = cx - size / 2; track.y = cy - size / 2;
  // 进度弧：dashPattern 模拟（从 3 点钟方向顺时针；线框稿够用）
  if (ratio > 0) {
    const arc = figma.createEllipse();
    arc.resize(size, size);
    arc.fills = [];
    arc.strokes = [solid(accent)];
    arc.strokeWeight = 12;
    arc.strokeCap = "ROUND";
    const C = Math.PI * size;
    arc.dashPattern = [Math.max(1, C * ratio - 12), C * (1 - ratio) + 13];
    parent.appendChild(arc);
    arc.x = cx - size / 2; arc.y = cy - size / 2;
  }
  return { track };
}

// 齿轮占位（圆环 + 中点）
function gear(parent, cx, cy, color, opacity = 1) {
  const g = figma.createEllipse();
  g.resize(22, 22);
  g.fills = [];
  g.strokes = [solid(color, opacity)];
  g.strokeWeight = 2;
  parent.appendChild(g);
  g.x = cx - 11; g.y = cy - 11;
  const dot = figma.createEllipse();
  dot.resize(6, 6);
  dot.fills = [solid(color, opacity)];
  parent.appendChild(dot);
  dot.x = cx - 3; dot.y = cy - 3;
}

function tabBar(parent, palette, activeIndex) {
  const items = ["Home", "Projects", "Insights"];
  const y = H - 74;
  items.forEach((label, i) => {
    const cx = W / 6 + i * (W / 3);
    const active = i === activeIndex;
    // 图标占位
    const dot = figma.createEllipse();
    dot.resize(10, 10);
    dot.fills = [solid(palette.accent, active ? 1 : 0.3)];
    parent.appendChild(dot);
    dot.x = cx - 5; dot.y = y;
    text(parent, label, 10, active ? "Medium" : "Regular", palette.fg,
      0, y + 16, { centerIn: cx, opacity: active ? 0.95 : 0.45 });
  });
}

function drawHome(p, x0) {
  const f = figma.createFrame();
  f.name = `DL-Home-${p.name}`;
  f.resize(W, H);
  f.cornerRadius = 40;
  f.fills = [solid(p.bg)];
  f.clipsContent = true;
  figma.currentPage.appendChild(f);
  f.x = x0; f.y = 120;

  const sec = p.fg; // 前景色引用

  // 顶栏：项目名 + 齿轮
  text(f, "Piano", 17, "SemiBold", sec, 24, 64, { opacity: 0.95 });
  text(f, "Long-term focus", 12, "Regular", sec, 24, 88, { opacity: 0.45 });
  gear(f, W - 40, 76, sec, 0.8);

  // 进度环：目标 100h，累计 72h（展示中间态 72%）
  ring(f, W / 2, 320, 240, p.accent, sec, 0.72, 0.18);
  text(f, "72.0", 46, "SemiBold", sec, 0, 302, { centerIn: W / 2 });
  text(f, "of 100 h", 14, "Regular", sec, 0, 352, { centerIn: W / 2, opacity: 0.5 });

  // 今日 / 本周
  text(f, "1.2 h", 22, "SemiBold", sec, 48, 480);
  text(f, "Today", 13, "Regular", sec, 48, 512, { opacity: 0.5 });
  text(f, "6.4 h", 22, "SemiBold", sec, 200, 480);
  text(f, "This week", 13, "Regular", sec, 200, 512, { opacity: 0.5 });

  // 开始按钮
  pill(f, (W - 200) / 2, 576, 200, 56, solid(p.accent), 28);
  text(f, "Start", 18, "SemiBold", p.buttonText, 0, 594, { centerIn: W / 2 });

  // 最近一次记录
  pill(f, 24, 668, W - 48, 72, solid(p.fg, 0.06), 16);
  text(f, "Yesterday · 45 min", 15, "Medium", sec, 40, 684, { opacity: 0.9 });
  text(f, "Chopin — Nocturne Op.9", 13, "Regular", sec, 40, 708, { opacity: 0.45 });

  tabBar(f, p, 0);
  return f;
}

function drawTimer(p, x0) {
  const f = figma.createFrame();
  f.name = `DL-Timer-${p.name}`;
  f.resize(W, H);
  f.cornerRadius = 40;
  f.fills = [solid(p.bg)];
  f.clipsContent = true;
  figma.currentPage.appendChild(f);
  f.x = x0; f.y = 120;

  const sec = p.fg;

  // 顶部：项目名 + 返回
  text(f, "‹", 22, "Regular", sec, 28, 60, { opacity: 0.6 });
  text(f, "Piano", 17, "SemiBold", sec, 0, 64, { centerIn: W / 2 });

  // 沉浸计时环（当前段呼吸环，示意 30%）
  ring(f, W / 2, 330, 280, p.accent, sec, 0.3, 0.14);
  text(f, "01:23:45", 48, "SemiBold", sec, 0, 310, { centerIn: W / 2, letterSpacing: 2 });
  text(f, "running · since 09:12", 13, "Regular", sec, 0, 366, { centerIn: W / 2, opacity: 0.5 });

  // 今日小计（避开环底边）
  text(f, "Today 1.2 h · Total 72.0 h", 13, "Regular", sec, 0, 500, { centerIn: W / 2, opacity: 0.5 });

  // 暂停 / 结束
  pill(f, 36, 560, 148, 52, solid(p.fg, 0.08), 26);
  text(f, "Pause", 16, "Medium", p.accent, 0, 576, { centerIn: 110 });
  pill(f, 209, 560, 148, 52, solid(p.accent), 26);
  text(f, "End session", 16, "SemiBold", p.buttonText, 0, 576, { centerIn: 283 });

  // 备注输入
  pill(f, 36, 644, W - 72, 56, solid(p.fg, 0.05), 14);
  text(f, "Add a note (optional)", 14, "Regular", sec, 52, 662, { opacity: 0.35 });

  // 沉浸页无 Tab Bar —— 底部留白即设计意图
  text(f, "(immersive · no tab bar)", 10, "Regular", sec, 0, H - 40, { centerIn: W / 2, opacity: 0.25 });
  return f;
}

// 画布标题
text(figma.currentPage, "Deeplog — Home & Timer draft v0.1", 24, "SemiBold",
  { r: 0.3, g: 0.3, b: 0.3 }, 0, 40);
text(figma.currentPage, "两套配色对照：左起 Home-Glacier / Home-Sage / Timer-Glacier / Timer-Sage",
  13, "Regular", { r: 0.45, g: 0.45, b: 0.45 }, 0, 78);

drawHome(palettes.glacier, 0);
drawHome(palettes.sage, W + 80);
drawTimer(palettes.glacier, (W + 80) * 2);
drawTimer(palettes.sage, (W + 80) * 3);

console.log("DRAFT_DONE");
