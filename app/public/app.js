const form = document.getElementById("shorten-form");
const input = document.getElementById("url-input");
const errorEl = document.getElementById("error");
const result = document.getElementById("result");
const shortUrl = document.getElementById("short-url");
const copyBtn = document.getElementById("copy-btn");

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  errorEl.hidden = true;
  result.hidden = true;

  let res;
  try {
    res = await fetch("/links", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ url: input.value.trim() }),
    });
  } catch {
    showError("Network error - is the server up?");
    return;
  }

  const body = await res.json().catch(() => ({}));
  if (!res.ok) {
    showError(body.error || `Request failed (${res.status})`);
    return;
  }

  const href = `${location.origin}/${body.code}`;
  shortUrl.href = href;
  shortUrl.textContent = href;
  result.hidden = false;
});

copyBtn.addEventListener("click", async () => {
  try {
    await navigator.clipboard.writeText(shortUrl.href);
    copyBtn.textContent = "Copied";
  } catch {
    copyBtn.textContent = "Copy failed";
  }
  setTimeout(() => { copyBtn.textContent = "Copy"; }, 1500);
});

function showError(message) {
  errorEl.textContent = message;
  errorEl.hidden = false;
}
