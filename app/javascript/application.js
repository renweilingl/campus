// layui 的模块工厂全部内联打包在 layui/layui.js 里（dist 版本内置 layui.all，
// 不会再去请求 modules/*.js），但模块要经 layui.use 才会实例化。
//
// element 负责 layui-nav 的下拉展开与 .layui-nav-bar 滑块；
// form 负责把原生 select / checkbox / radio 换成 layui 皮肤。
// 这里显式再 render 一次，不依赖模块加载时是否自动渲染静态表单。
//
// 页面级脚本请写在视图的 content_for(:page_scripts) 里，不要堆到这个文件。
layui.use([ "element", "form" ], function () {
  layui.form.render();
});

// ---------------------------------------------------------------------------
// 深色模式：首屏的主题值由 layout 里的同步脚本写入 <html data-theme>，
// 这里只负责「点击切换 + 记住选择」。首次访问跟随系统偏好，
// 用户手动切过一次以后就以 localStorage 为准。
// ---------------------------------------------------------------------------
(function () {
  var STORAGE_KEY = "campus-theme";
  var root = document.documentElement;
  var button = document.getElementById("campusThemeToggle");
  if (!button) return;

  function apply(theme) {
    root.setAttribute("data-theme", theme);
    button.setAttribute("aria-pressed", theme === "dark" ? "true" : "false");
    button.setAttribute("title", theme === "dark" ? "切换到浅色模式" : "切换到深色模式");
  }

  apply(root.getAttribute("data-theme") === "dark" ? "dark" : "light");

  button.addEventListener("click", function () {
    var next = root.getAttribute("data-theme") === "dark" ? "light" : "dark";
    apply(next);
    try {
      localStorage.setItem(STORAGE_KEY, next);
    } catch (e) {
      // 隐私模式写不进去时只在本次会话生效，不打断交互
    }
  });
})();

// ---------------------------------------------------------------------------
// 菜品列表：分类筛选、关键词搜索、排序都在本地完成。
// 卡片带 data-* 属性，服务端不做二次请求，避免为纯展示操作新增路由。
// ---------------------------------------------------------------------------
(function () {
  var grid = document.getElementById("dishGrid");
  if (!grid) return;

  var cards = Array.prototype.slice.call(grid.querySelectorAll("[data-dish-card]"));
  var chips = Array.prototype.slice.call(document.querySelectorAll("[data-dish-cat]"));
  var search = document.getElementById("dishSearch");
  var sort = document.getElementById("dishSort");
  var empty = document.getElementById("dishEmpty");
  var counter = document.getElementById("dishCount");

  var activeCat = "all";
  var keyword = "";

  function sortCards() {
    if (!sort) return;
    var key = sort.value;
    var sorted = cards.slice();

    sorted.sort(function (a, b) {
      if (key === "price-asc") return Number(a.dataset.price) - Number(b.dataset.price);
      if (key === "price-desc") return Number(b.dataset.price) - Number(a.dataset.price);
      if (key === "stock-asc") return Number(a.dataset.stock) - Number(b.dataset.stock);
      if (key === "stock-desc") return Number(b.dataset.stock) - Number(a.dataset.stock);
      // 默认按推荐指数（服务端已排好序，这里恢复初始顺序）
      return Number(b.dataset.recommend) - Number(a.dataset.recommend);
    });

    var fragment = document.createDocumentFragment();
    sorted.forEach(function (card) { fragment.appendChild(card); });
    grid.appendChild(fragment);
  }

  function applyFilter() {
    var shown = 0;

    cards.forEach(function (card) {
      var matchCat = activeCat === "all" || card.dataset.cat === activeCat;
      var matchKeyword = !keyword || card.dataset.name.indexOf(keyword) !== -1;
      var visible = matchCat && matchKeyword;
      card.classList.toggle("is-hidden", !visible);
      if (visible) shown += 1;
    });

    if (empty) empty.classList.toggle("is-on", shown === 0);
    if (counter) counter.textContent = shown;
  }

  chips.forEach(function (chip) {
    chip.addEventListener("click", function () {
      activeCat = chip.dataset.dishCat;
      chips.forEach(function (other) {
        other.classList.toggle("is-on", other === chip);
        other.setAttribute("aria-pressed", other === chip ? "true" : "false");
      });
      applyFilter();
    });
  });

  if (search) {
    search.addEventListener("input", function () {
      keyword = search.value.trim().toLowerCase();
      applyFilter();
    });
  }

  if (sort) {
    sort.addEventListener("change", function () {
      sortCards();
      applyFilter();
    });
  }

  // 服务端已按推荐排好序，首次进入只需初始化可见性
  applyFilter();
})();

// 订单工作台的自动刷新：店员把页面挂在备餐台上，不想每单都手点刷新。
// 只刷新页面本身（服务端渲染），不做局部替换——状态、角标、统计口径统一由后端算。
(function () {
  var toggle = document.querySelector("[data-auto-refresh]");
  if (!toggle) return;

  var KEY = "campus-orders-autorefresh";
  var INTERVAL = 30000;
  var timer = null;

  function start() {
    if (timer) return;
    timer = window.setInterval(function () {
      // 切到别的标签页时别刷，回来再继续；顺便省掉无谓请求
      if (document.visibilityState === "visible") window.location.reload();
    }, INTERVAL);
  }

  function stop() {
    if (!timer) return;
    window.clearInterval(timer);
    timer = null;
  }

  var saved = true;
  try { saved = window.localStorage.getItem(KEY) !== "0"; } catch (e) { /* 隐私模式 */ }

  toggle.checked = saved;
  if (saved) start();

  toggle.addEventListener("change", function () {
    try { window.localStorage.setItem(KEY, toggle.checked ? "1" : "0"); } catch (e) { /* 忽略 */ }
    if (toggle.checked) { start(); } else { stop(); }
  });
})();
