import {chromium} from "playwright";
import {serve} from "@abap-documents/tools/tools/app/serve.mjs";
import assert from "node:assert/strict";
import fs from "node:fs/promises";

const server = process.env.DEMO_URL ? null : await serve(0);
const url = process.env.DEMO_URL || "http://127.0.0.1:" + server.address().port + "/app-textblock-editor/";
let browser, page;
try {
  browser = await chromium.launch();
  page = await browser.newPage({viewport: {width: 1600, height: 1000}});
  const failures = [];
  page.on("pageerror", error => failures.push(error.message));
  page.on("console", msg => {
    if (msg.type() === "error") console.error(msg.text().slice(0, 400));
  });
  page.on("request", req => {
    if (req.method() === "POST") failures.push("Unexpected network POST " + req.url());
  });
  const click = name => page.getByRole("button", {name, exact: true}).first().click();
  const visible = text => page.getByText(text, {exact: false}).first().waitFor({timeout: 90000});
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await visible("ORDER_CONFIRMATION / EN / 5 paragraphs");
  const frameField = page.getByRole("textbox", {name: "Button link (https://)", exact: true});
  assert.equal(await frameField.count(), 0, "The email frame is off without ?frame=1");

  async function checkExport(button, filename, signature) {
    const [file] = await Promise.all([page.waitForEvent("download"), click(button)]);
    assert.equal(file.suggestedFilename(), filename);
    const content = await fs.readFile(await file.path());
    assert.ok(content.includes(signature), "Unexpected export content");
    console.log(url, filename, content.length, "bytes");
  }
  // Every field has the name its label shows.
  for (const name of ["Block name", "Language key", "One paragraph per line", "Values (one NAME=value per line)", "Plain text", "HTML fragment", "Version number"])
    assert.equal(await page.getByRole("textbox", {name, exact: true}).count(), 1, name);
  await checkExport("PDF", "message.pdf", "%PDF");
  await checkExport("HTML source", "message.html.txt", "<");
  // A text file in the code page of Windows is read; one with no text keeps what is there.
  const source = page.getByRole("textbox", {name: "One paragraph per line", exact: true});
  const open = (name, buffer) => page.locator("input[type=file]").first().setInputFiles({name, mimeType: "text/plain", buffer});
  await open("windows.txt", Buffer.from("Gr\xf6\xdfe \x80 5\r\n", "latin1"));
  await visible("ORDER_CONFIRMATION / EN / 1 paragraph");
  assert.match(await source.inputValue(), /^Größe € 5/);
  await open("empty.txt", Buffer.from([0xEF, 0xBB, 0xBF]));
  await visible("The current text is unchanged.");
  assert.match(await source.inputValue(), /^Größe € 5/);
  await click("Save version");
  await visible("Saved as version 1.");
  await page.evaluate(app => sessionStorage.setItem("adoc.transfer." + app, JSON.stringify({
    project: {name: "Smoke"}, title: "Smoke", buyer: "Example", number: "42", rows: "Pump;2;", source: "Hello", until: Date.now()+60000
  })), "z2ui5_cl_text_editor");
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await page.getByText("Return snapshot to Studio", {exact:true}).waitFor({timeout:90000});
  await page.getByText('Tools · Alt+M',{exact:true}).waitFor();
  await page.keyboard.press('Alt+m');
  await page.locator('details[open] nav a[href="/app-branding-editor/"]').waitFor();
  await page.keyboard.press('Alt+m');

  // The email frame, as app-html-editor had it: ?frame=1 starts with it, the box switches it.
  async function htmlSource() {
    const [file] = await Promise.all([page.waitForEvent("download"), click("HTML source")]);
    return (await fs.readFile(await file.path())).toString();
  }
  await page.goto(url + "?frame=1", {waitUntil: "domcontentloaded"});
  await visible("Dispatch notice / EN / 5 paragraphs");
  await frameField.waitFor();
  const framed = await htmlSource();
  assert.match(framed, /^<div style="max-width:680px[^>]*><h2 style="color:#963742">Dispatch notice<\/h2><\/div><h1>Order 4711<\/h1>/);
  // The preview shows the frame itself: its title in the color of the theme and its button.
  const preview = page.frameLocator('iframe[title="Email preview"]');
  const color = (locator, name) => locator.evaluate((node, name) => getComputedStyle(node)[name], name);
  assert.equal(await color(preview.getByText("Dispatch notice", {exact: true}), "color"), "rgb(150, 55, 66)");
  assert.equal(await preview.getByText("Open order", {exact: true}).count(), 0, "No button without a destination");
  await frameField.fill("http://example.org/orders/4711");
  await click("Preview");
  await visible("The button has no link.");
  await frameField.fill("https://example.org/orders/4711");
  await click("Preview");
  const button = preview.getByRole("link", {name: "Open order", exact: true});
  await button.waitFor({timeout: 15000});
  // Outlook gives a link no box: the cell around it has the color of the button.
  assert.equal(await color(button.locator("xpath=ancestor::td[1]"), "backgroundColor"), "rgb(150, 55, 66)");
  assert.equal(await color(button, "color"), "rgb(255, 255, 255)");
  // The other theme shows at once.
  await page.getByRole("checkbox", {name: "Ocean theme", exact: true}).click();
  await page.waitForFunction(() => !document.querySelector('iframe[title="Email preview"]').srcdoc.includes("#963742"), null, {timeout: 15000});
  await checkExport("PDF", "message.pdf", "%PDF");
  await checkExport("DOCX", "message.docx", "PK");
  await page.getByRole("checkbox", {name: "Email frame", exact: true}).click();
  await frameField.waitFor({state: "detached"});
  assert.equal(await page.locator('iframe[title="Email preview"]').count(), 0);
  assert.match(await htmlSource(), /^<h1>Order 4711<\/h1>/);
  assert.deepEqual(failures, []);
} catch (error) {
  console.error(await page?.locator("body").innerText({timeout: 3000}).catch(() => ""));
  throw error;
} finally {
  await browser?.close();
  server?.close();
}
