// Spike or Stay: small progressive enhancements. The page works without this file:
// cards link to /trend pages and the stat cards are just counts.
(() => {
  const $ = (selector, root = document) => root.querySelector(selector);
  const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];

  // ---------- 1. Stat cards filter the product grid ----------
  let activeFilter = null;

  function applyFilter(key, name) {
    activeFilter = key;
    $$(".stat[data-filter]").forEach((button) => button.setAttribute("aria-pressed", String(button.dataset.filter === key)));
    let shown = 0;
    $$(".product-card").forEach((card) => {
      const visible = !key || card.dataset.group === key;
      card.hidden = !visible;
      if (visible) shown += 1;
    });
    const status = $(".filter-status");
    if (status) {
      status.hidden = !key;
      if (key) $("[data-filter-name]", status).textContent = name;
    }
    const empty = $(".filter-empty");
    if (empty) empty.hidden = shown > 0;
  }

  // ---------- 2. Clicking a card opens its trend panel in a dialog ----------
  const dialog = $(".trend-dialog");
  let trendRequest = null; // only the latest click may fill the panel

  async function openTrend(url) {
    if (!dialog || !dialog.showModal) {
      window.location.href = url;
      return;
    }
    const body = $(".dialog-body", dialog);
    body.innerHTML = '<p class="dialog-loading">Loading trend…</p>';
    trendRequest?.abort();
    const request = trendRequest = new AbortController();
    if (!dialog.open) dialog.showModal();
    body.focus(); // start at the panel, not on the close button
    try {
      const response = await fetch(url, { headers: { "X-Requested-With": "XMLHttpRequest" }, signal: request.signal });
      const html = await response.text(); // our own server-rendered partial
      // An error from /trend explains itself (no such article, too many charts, Wikipedia down).
      if (!response.ok && !html.includes('class="error-panel"')) throw new Error(String(response.status));
      body.innerHTML = html;
    } catch (error) {
      if (request.signal.aborted) return; // closed, or another card was opened
      body.innerHTML = '<p class="dialog-loading">Couldn’t load this trend. Try again in a moment.</p>';
    }
  }

  // Clicking the dark backdrop (outside the panel) closes the dialog.
  if (dialog) {
    dialog.addEventListener("click", (event) => {
      if (event.target === dialog) dialog.close();
    });
    dialog.addEventListener("close", () => trendRequest?.abort());
  }

  document.addEventListener("click", (event) => {
    const stat = event.target.closest(".stat[data-filter]");
    if (stat) {
      const key = stat.dataset.filter;
      applyFilter(activeFilter === key ? null : key, $(".stat-label", stat).textContent);
      return;
    }
    if (event.target.closest("[data-filter-clear]")) {
      applyFilter(null);
      return;
    }

    // The card's own "View trend" link, or a click anywhere on the card that isn't a control.
    let link = event.target.closest("a[data-trend]");
    if (!link) {
      const card = event.target.closest(".product-card.is-clickable");
      const onControl = event.target.closest("a, button, input, label, details, summary, form");
      if (card && !onControl) link = $("a[data-trend]", card);
    }
    if (link && !event.metaKey && !event.ctrlKey && !event.shiftKey) {
      event.preventDefault();
      openTrend(link.href);
    }
  });

  // ---------- 3. Chart tooltip: crosshair and dot, by mouse, tap or arrow keys ----------
  function hideHover(svg) {
    $$(".hover-line, .hover-dot", svg).forEach((el) => el.setAttribute("visibility", "hidden"));
    const tip = svg.parentElement.querySelector(".chart-tooltip");
    if (tip) tip.hidden = true;
  }

  // [x, y, "Week of …", views] for each week on the chart.
  function chartPoints(svg) {
    if (!svg.points) svg.points = JSON.parse(svg.dataset.points);
    return svg.points;
  }

  function showPoint(svg, index) {
    const point = chartPoints(svg)[index];
    const box = svg.getBoundingClientRect();
    const viewBox = svg.viewBox.baseVal;
    svg.pointIndex = index; // where the arrow keys carry on from

    const line = $(".hover-line", svg);
    const dot = $(".hover-dot", svg);
    line.setAttribute("x1", point[0]);
    line.setAttribute("x2", point[0]);
    dot.setAttribute("cx", point[0]);
    dot.setAttribute("cy", point[1]);
    line.setAttribute("visibility", "visible");
    dot.setAttribute("visibility", "visible");

    const tip = svg.parentElement.querySelector(".chart-tooltip");
    const views = document.createElement("strong");
    views.textContent = point[3].toLocaleString() + " views";
    const week = document.createElement("span");
    week.textContent = point[2];
    tip.replaceChildren(views, week);
    tip.hidden = false;
    const left = (point[0] / viewBox.width) * box.width;
    tip.style.left = Math.min(Math.max(left, 70), box.width - 70) + "px";
    tip.style.top = (point[1] / viewBox.height) * box.height + "px";
  }

  function followPointer(event) {
    const svg = event.target instanceof Element ? event.target.closest(".chart-svg") : null;
    $$(".chart-svg").forEach((other) => { if (other !== svg) hideHover(other); });
    if (!svg) return;

    const box = svg.getBoundingClientRect();
    const x = ((event.clientX - box.left) / box.width) * svg.viewBox.baseVal.width;
    const points = chartPoints(svg);
    showPoint(svg, points.reduce((best, p, i) => (Math.abs(p[0] - x) < Math.abs(points[best][0] - x) ? i : best), 0));
  }

  document.addEventListener("pointermove", followPointer);
  document.addEventListener("pointerdown", followPointer); // a tap on a phone doesn't move

  document.addEventListener("keydown", (event) => {
    const svg = event.target instanceof Element ? event.target.closest(".chart-svg") : null;
    if (!svg) return;
    const last = chartPoints(svg).length - 1;
    const now = svg.pointIndex ?? last + 1; // the first press lands on the latest week
    const next = { ArrowLeft: now - 1, ArrowRight: now + 1, Home: 0, End: last }[event.key];
    if (next === undefined) return;
    event.preventDefault();
    showPoint(svg, Math.min(Math.max(next, 0), last));
  });

  document.addEventListener("focusout", (event) => {
    if (event.target instanceof Element && event.target.matches(".chart-svg")) hideHover(event.target);
  });

  // ---------- 4. Light / dark toggle ----------
  // Dark is the default look; a saved choice is set as <html data-theme>.
  const root = document.documentElement;
  const currentTheme = () => root.dataset.theme || "dark";

  function syncThemeToggles() {
    const dark = currentTheme() === "dark";
    $$("[data-theme-toggle]").forEach((button) => {
      button.setAttribute("aria-pressed", String(dark));
      button.setAttribute("aria-label", dark ? "Switch to light mode" : "Switch to dark mode");
    });
  }

  document.addEventListener("click", (event) => {
    if (!event.target.closest("[data-theme-toggle]")) return;
    const next = currentTheme() === "dark" ? "light" : "dark";
    root.dataset.theme = next;
    try {
      localStorage.setItem("theme", next);
    } catch (error) {
      // Private browsing can block storage: the switch still applies to this page.
    }
    syncThemeToggles();
  });

  syncThemeToggles();

  // ---------- 6. Mobile menu ----------
  // The button is hidden until this runs, so without JS nobody gets a dead button
  // (the footer has the same links). Escape and link clicks close it; focus returns to the button.
  const menuButton = $("[data-menu-toggle]");
  const menu = $("#site-menu");
  if (menuButton && menu) {
    menuButton.hidden = false;
    const setMenu = (open, { restoreFocus = false } = {}) => {
      menuButton.setAttribute("aria-expanded", String(open));
      menuButton.setAttribute("aria-label", open ? "Close menu" : "Menu");
      menu.hidden = !open;
      if (open) $("a", menu)?.focus();
      else if (restoreFocus) menuButton.focus();
    };
    menuButton.addEventListener("click", () => setMenu(menu.hidden));
    menu.addEventListener("click", (event) => { if (event.target.closest("a")) setMenu(false); });
    document.addEventListener("keydown", (event) => {
      if (event.key === "Escape" && !menu.hidden) setMenu(false, { restoreFocus: true });
    });
    document.addEventListener("click", (event) => {
      if (!menu.hidden && !event.target.closest("#site-menu, [data-menu-toggle]")) setMenu(false);
    });
    // Back to a wide screen: the panel isn't needed.
    window.matchMedia("(min-width: 1041px)").addEventListener("change", (e) => { if (e.matches) setMenu(false); });
  }

  // ---------- 5. Sections loaded after the page (dashboard cards, Discover results) ----------
  // The server renders the page shell at once; the slow, Wikipedia-backed part comes from
  // data-lazy-src. Without JS, the <noscript> link loads the full page instead.
  async function loadLazy(section) {
    try {
      const response = await fetch(section.dataset.lazySrc, { headers: { "X-Requested-With": "XMLHttpRequest" } });
      if (!response.ok) throw new Error(String(response.status));
      const holder = document.createElement("div");
      holder.innerHTML = await response.text(); // our own server-rendered partial
      section.replaceWith(...holder.childNodes);
    } catch (error) {
      section.setAttribute("aria-busy", "false");
      const status = $(".lazy-status", section);
      status.textContent = "Couldn’t load this from Wikipedia. ";
      const retry = document.createElement("button");
      retry.type = "button";
      retry.className = "link-button";
      retry.textContent = "Try again";
      retry.addEventListener("click", () => {
        status.textContent = "Loading…";
        section.setAttribute("aria-busy", "true");
        loadLazy(section);
      });
      status.append(retry);
    }
  }
  $$("[data-lazy-src]").forEach(loadLazy);
})();
