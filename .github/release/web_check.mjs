// Opens the web build in headless Chrome and checks that the engine starts
// and the title screen runs for a while without a script error.
import { chromium } from "playwright-core";

const url = process.argv[2];
const browser = await chromium.launch({
  executablePath: process.env.CHROME_PATH || "/usr/bin/google-chrome",
  args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"],
});
const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
const log = [];
let started = false;
page.on("console", (m) => {
  const t = m.text();
  log.push(`[${m.type()}] ${t}`);
  if (t.includes("Godot Engine v")) started = true;
});
page.on("pageerror", (e) => log.push(`[pageerror] ${e.message}`));
await page.goto(url);
await page.waitForTimeout(40000);
// The screenshot is a courtesy: software WebGL can keep the page too busy
// to answer in time, which says nothing about the game.
try {
  await page.screenshot({ path: "web_title.png", timeout: 60000 });
} catch (e) {
  console.log(`No screenshot: ${e.message.split("\n")[0]}`);
}
await browser.close();
console.log(log.join("\n"));
const bad = log.filter((l) => /SCRIPT ERROR|Parse Error|\[pageerror\]/.test(l));
if (!started) {
  console.error("The engine never started.");
  process.exit(1);
}
if (bad.length) {
  console.error("Errors in the web build:\n" + bad.join("\n"));
  process.exit(1);
}
console.log("Web build started and ran without script errors.");
