const API_BASE = "https://artwork.gohk.xyz/api/v1/daily";
const SOURCES = ["met", "cma", "vam"];

const museumGrid = document.getElementById("museum-grid");
const statusEl = document.getElementById("gallery-status");
const orientationButtons = document.querySelectorAll(".seg-btn[data-orientation]");
const epaperToggle = document.getElementById("epaper-toggle");

let activeOrientation = "any";
let activeAbortController = null;

function isSafeHttpsUrl(value) {
  if (typeof value !== "string" || value.length === 0) return false;
  try {
    const parsed = new URL(value);
    return parsed.protocol === "https:";
  } catch {
    return false;
  }
}

function updateCard(card, data) {
  const titleEl = card.querySelector('[data-field="title"]');
  const artistEl = card.querySelector('[data-field="artist"]');
  const dateEl = card.querySelector('[data-field="date"]');
  const mediumEl = card.querySelector('[data-field="medium"]');
  const museumEl = card.querySelector('[data-field="museumName"]');
  const imgEl = card.querySelector('[data-field="image"]');
  const linkEl = card.querySelector('[data-field="sourceUrl"]');

  const title = data.title?.trim() || "Untitled Artwork";
  const artist = data.artist?.trim() || "Unknown Artist";
  const date = data.date?.trim() || "Undated";
  const mediumParts = [data.medium?.trim(), data.department?.trim()].filter(Boolean);

  if (titleEl) titleEl.textContent = title;
  if (artistEl) artistEl.textContent = artist;
  if (dateEl) dateEl.textContent = date;
  if (mediumEl) mediumEl.textContent = mediumParts.join(" \u00b7 ");
  if (museumEl && data.museumName) museumEl.textContent = data.museumName;

  if (imgEl && isSafeHttpsUrl(data.imageUrl)) {
    imgEl.src = data.imageUrl;
    imgEl.alt = `${title} by ${artist}`;
    if (data.image?.width && data.image?.height) {
      imgEl.width = data.image.width;
      imgEl.height = data.image.height;
    }
  }

  if (linkEl && isSafeHttpsUrl(data.sourceUrl)) {
    linkEl.href = data.sourceUrl;
  }
}

function markCardFallback(card) {
  const artistEl = card.querySelector('[data-field="artist"]');
  const dateEl = card.querySelector('[data-field="date"]');
  if (dateEl && dateEl.textContent.includes("Loading")) {
    dateEl.textContent = "Preview";
  }
  if (artistEl && artistEl.textContent.includes("Fetching")) {
    artistEl.textContent = "Daily feed temporarily unavailable";
  }
}

async function loadMuseums(orientation) {
  if (activeAbortController) {
    activeAbortController.abort();
  }
  activeAbortController = new AbortController();
  const { signal } = activeAbortController;

  if (statusEl) {
    statusEl.textContent = `Loading daily museum artworks (${orientation} orientation)…`;
  }

  const results = await Promise.allSettled(
    SOURCES.map(async (source) => {
      const url = new URL(API_BASE);
      url.searchParams.set("source", source);
      url.searchParams.set("orientation", orientation);
      const response = await fetch(url, { signal });
      if (!response.ok) {
        throw new Error(`HTTP ${response.status}`);
      }
      return { source, data: await response.json() };
    })
  );

  if (signal.aborted) return;

  let loadedCount = 0;
  for (const result of results) {
    if (result.status === "fulfilled") {
      const { source, data } = result.value;
      const card = museumGrid?.querySelector(`[data-source="${source}"]`);
      if (card && data) {
        updateCard(card, data);
        loadedCount += 1;
      }
    }
  }

  for (const source of SOURCES) {
    const failed = results.find(
      (r, idx) => SOURCES[idx] === source && r.status === "rejected"
    );
    if (failed) {
      const card = museumGrid?.querySelector(`[data-source="${source}"]`);
      if (card) markCardFallback(card);
    }
  }

  if (statusEl) {
    statusEl.textContent = `Loaded ${loadedCount} of ${SOURCES.length} daily museum artworks.`;
  }
}

orientationButtons.forEach((button) => {
  button.addEventListener("click", () => {
    const nextOrientation = button.dataset.orientation || "any";
    if (nextOrientation === activeOrientation) return;
    activeOrientation = nextOrientation;

    orientationButtons.forEach((btn) => {
      btn.setAttribute("aria-pressed", String(btn === button));
    });

    loadMuseums(activeOrientation);
  });
});

if (epaperToggle && museumGrid) {
  epaperToggle.addEventListener("click", () => {
    const isPressed = epaperToggle.getAttribute("aria-pressed") === "true";
    const nextState = !isPressed;
    epaperToggle.setAttribute("aria-pressed", String(nextState));
    epaperToggle.textContent = `ePaper Tone: ${nextState ? "On" : "Off"}`;
    museumGrid.classList.toggle("is-epaper", nextState);
  });
}

loadMuseums(activeOrientation);
