import assert from "node:assert/strict";
import { chromium } from "playwright";

const url = process.env.TEST_BASE_URL || "http://127.0.0.1:5173/";
const browser = await chromium.launch({args:["--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
try {
  const page = await browser.newPage({viewport:{width:844,height:390},isMobile:true,hasTouch:true});
  page.setDefaultTimeout(45000);
  const errors = [];
  page.on("pageerror", error => errors.push(error.message));
  page.on("response", response => { if (response.status() >= 400) errors.push(response.status()+" "+response.url()); });
  const tap = (name,id) => page.locator('[data-action="'+name+'"]'+(id?'[data-id="'+id+'"]':'')).first().tap();
  await page.goto(url);
  await tap("modes"); await tap("choose-mode","sprint"); await tap("choose-map","coast"); await tap("start");
  await page.locator(".yard-opening .skip-film").tap();
  for (const id of ["mira","vega","hana","sable","jules","noor"]) {
    await page.locator(".yard-map-button").tap();
    await page.locator('[data-person="'+id+'"]').tap();
    await page.locator(".yard-conversation:visible").waitFor();
    await page.waitForFunction(id => {
      const video = document.querySelector(".yard-voice-film");
      return !video.hidden && video.currentTime>.1 && video.currentSrc.includes(id+"-intro");
    },id);
    await page.locator(".yard-brief").tap();
    await page.waitForFunction(id => document.querySelector(".yard-voice-film").currentSrc.includes(id+"-brief"),id);
    console.log(id, await page.locator(".yard-conversation p").innerText());
    await page.locator(".yard-away").tap();
  }
  await tap("skip-meet"); await page.locator("#hud").waitFor();
  assert.equal(await page.evaluate(() => document.documentElement.scrollWidth),844);
  assert.deepEqual(errors,[]);
  console.log("All six yard stations and the solo race start passed.");
} finally {
  await browser.close();
}
