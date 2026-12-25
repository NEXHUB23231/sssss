/** True when an ad blocker hides a harmless test element or stops a request to an ad server. */
export async function hasAdBlocker(): Promise<boolean> {
  const bait = document.createElement("div");
  bait.className = "adsbox ad-banner ad-placement textads banner-ads pub_300x250";
  bait.style.cssText = "position:absolute;left:-999px;top:0;width:10px;height:10px";
  bait.innerHTML = "&nbsp;";
  document.body.append(bait);
  const request = fetch("https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js", { mode: "no-cors", cache: "no-store" }).then(() => false, () => navigator.onLine);
  // a slow answer is not a blocked one
  const refused = await Promise.race([request, new Promise<boolean>((r) => setTimeout(() => r(false), 4000))]);
  await new Promise((r) => setTimeout(r, 150));
  const hidden = !bait.isConnected || bait.offsetHeight === 0 || getComputedStyle(bait).visibility === "hidden";
  bait.remove();
  return refused || hidden;
}
