import {
  emoji_version,
  emoji_count,
  emoji_search,
  emoji_inspect,
  emoji_name,
  emoji_group,
  emoji_stats,
  emoji_skin,
  emoji_extract,
  emoji_random,
} from "./playground.js";

const $ = (sel) => document.querySelector(sel);
const $$ = (sel) => Array.from(document.querySelectorAll(sel));
const setText = (id, text) => {
  const node = $(id);
  if (node) node.textContent = text;
};

/* ---------- 主题 ---------- */

const THEME_KEY = "emoji-mbt-theme";
const themeToggle = $("#theme-toggle");

function applyTheme(theme) {
  document.documentElement.dataset.theme = theme;
  if (themeToggle) {
    themeToggle.textContent = theme === "dark" ? "◐" : "☀";
    themeToggle.setAttribute(
      "aria-label",
      theme === "dark" ? "切换到浅色主题" : "切换到深色主题",
    );
    themeToggle.title = themeToggle.getAttribute("aria-label");
  }
}

if (themeToggle) {
  themeToggle.addEventListener("click", () => {
    const next = document.documentElement.dataset.theme === "dark" ? "light" : "dark";
    applyTheme(next);
    try {
      localStorage.setItem(THEME_KEY, next);
    } catch {
      /* 隐私模式忽略 */
    }
  });
  applyTheme(document.documentElement.dataset.theme === "light" ? "light" : "dark");
}

/* ---------- 解析与渲染 ---------- */

function parseRows(text) {
  if (!text) return [];
  return text
    .split("\n")
    .filter((line) => line.length > 0)
    .map((line) => {
      const [glyph, code, name, version] = line.split("\t");
      return {
        glyph: glyph || "?",
        code: code && code !== "-" ? code : "",
        name: name || "",
        version: version || "",
      };
    });
}

function chip(row) {
  const item = document.createElement("span");
  item.className = "emoji-chip";
  const glyph = document.createElement("span");
  glyph.className = "g";
  glyph.textContent = row.glyph;
  const meta = document.createElement("span");
  meta.className = "m";
  const name = document.createElement("strong");
  name.textContent = row.name || row.code || row.glyph;
  const detail = document.createElement("span");
  const parts = [];
  if (row.code) parts.push(row.code);
  if (row.version) parts.push(`U ${row.version}`);
  detail.textContent = parts.join(" · ");
  meta.append(name, detail);
  item.append(glyph, meta);
  return item;
}

function renderChips(container, text) {
  const rows = parseRows(text);
  container.replaceChildren();
  if (rows.length === 0) {
    container.textContent = "没有匹配结果";
    return 0;
  }
  const fragment = document.createDocumentFragment();
  rows.forEach((row) => fragment.append(chip(row)));
  container.append(fragment);
  return rows.length;
}

function renderDetail(container, text, groupText) {
  const rows = parseRows(text);
  container.replaceChildren();
  if (rows.length === 0) {
    container.textContent = "未找到：试试 glyph、CLDR 名称或 shortcode";
    return false;
  }
  const row = rows[0];
  const glyph = document.createElement("span");
  glyph.className = "g";
  glyph.textContent = row.glyph;
  const dl = document.createElement("dl");
  const group = groupText ? groupText.split("\t") : [];
  const entries = [
    ["name", row.name || "—"],
    ["shortcode", row.code || "—"],
    ["group", group[0] ? `${group[0]}（${group[1]} 个）` : "—"],
    ["Unicode 版本", row.version || "—"],
  ];
  entries.forEach(([key, value]) => {
    const dt = document.createElement("dt");
    dt.textContent = key;
    const dd = document.createElement("dd");
    dd.textContent = value;
    dl.append(dt, dd);
  });
  container.append(glyph, dl);
  return true;
}

function renderSkin(container, text) {
  const rows = text
    .split("\n")
    .map((line) => line.trim())
    .filter(Boolean);
  container.replaceChildren();
  if (rows.length === 0) {
    container.textContent = "未找到";
    return 0;
  }
  rows.forEach((glyph) => {
    const item = document.createElement("span");
    item.className = "g";
    item.textContent = glyph;
    container.append(item);
  });
  return rows.length;
}

/* ---------- 演示动作 ---------- */

function runSearch() {
  const term = $("#search-q").value.trim();
  const count = renderChips($("#search-out"), emoji_search(term));
  if (count === 0 && term.length === 0) {
    $("#search-out").textContent = "请输入关键词";
  }
}

function runInspect() {
  const query = $("#inspect-q").value.trim();
  renderDetail($("#inspect-out"), emoji_inspect(query), emoji_group(query));
}

function runSkin() {
  renderSkin($("#skin-out"), emoji_skin($("#skin-q").value.trim()));
}

function runExtract() {
  const count = renderChips($("#extract-out"), emoji_extract($("#extract-text").value));
  if (count === 0) {
    $("#extract-out").textContent = "未提取到 emoji";
  }
}

function runRandom() {
  const count = Number($("#random-n").value) || 12;
  renderChips($("#random-out"), emoji_random(count));
}

function runHero() {
  const wall = $("#hero-wall");
  const rows = parseRows(emoji_random(8));
  wall.replaceChildren();
  rows.forEach((row) => {
    const item = document.createElement("span");
    item.textContent = row.glyph;
    item.title = row.name || row.code;
    wall.append(item);
  });
  setText("#hero-status", `随机 8 个 · 共 ${emoji_count()} 个默认 emoji`);
}

const ACTIONS = {
  search: runSearch,
  inspect: runInspect,
  skin: runSkin,
  extract: runExtract,
  random: runRandom,
  hero: runHero,
};

$$("button[data-run]").forEach((button) => {
  button.addEventListener("click", () => {
    const action = ACTIONS[button.dataset.run];
    if (action) action();
  });
});

const ENTER_ACTIONS = [
  ["#search-q", "search"],
  ["#inspect-q", "inspect"],
  ["#skin-q", "skin"],
  ["#extract-text", "extract"],
  ["#random-n", "random"],
];

ENTER_ACTIONS.forEach(([selector, action]) => {
  const field = $(selector);
  if (!field) return;
  field.addEventListener("keydown", (event) => {
    if (event.key !== "Enter") return;
    event.preventDefault();
    const button = $(`button[data-run="${action}"]`);
    if (button) button.click();
  });
});

/* ---------- 复制 ---------- */

async function copyText(text) {
  if (navigator.clipboard && window.isSecureContext) {
    await navigator.clipboard.writeText(text);
    return;
  }
  const area = document.createElement("textarea");
  area.value = text;
  area.setAttribute("readonly", "");
  area.style.position = "fixed";
  area.style.opacity = "0";
  document.body.appendChild(area);
  area.select();
  document.execCommand("copy");
  document.body.removeChild(area);
}

$$("[data-copy-target]").forEach((button) => {
  button.addEventListener("click", async () => {
    const target = document.getElementById(button.dataset.copyTarget);
    if (!target) return;
    const original = button.textContent;
    try {
      await copyText(target.textContent.trim());
      button.textContent = "已复制";
    } catch {
      button.textContent = "复制失败";
    }
    setTimeout(() => {
      button.textContent = original;
    }, 1400);
  });
});

/* ---------- 导航高亮 ---------- */

const navLinks = $$(".nav a");
const sections = navLinks
  .map((link) => document.querySelector(link.getAttribute("href")))
  .filter(Boolean);

if ("IntersectionObserver" in window && sections.length > 0) {
  const observer = new IntersectionObserver(
    (entries) => {
      entries.forEach((entry) => {
        if (!entry.isIntersecting) return;
        navLinks.forEach((link) => {
          link.classList.toggle(
            "active",
            link.getAttribute("href") === `#${entry.target.id}`,
          );
        });
      });
    },
    { rootMargin: "-45% 0px -50% 0px", threshold: 0 },
  );
  sections.forEach((section) => observer.observe(section));
}

/* ---------- 初始化 ---------- */

setText("#hero-version", "18.0");
setText("#hero-count", String(emoji_count()));
runHero();
runSearch();
runInspect();
runSkin();
runExtract();
runRandom();

const stats = emoji_stats();
if (stats) {
  setText("#hero-groups", String(stats.split("\n").length));
}