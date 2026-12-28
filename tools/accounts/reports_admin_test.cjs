// Run with node --test reports_admin_test.cjs.
const { test } = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const html = require("node:fs").readFileSync(__dirname + "/reports_admin.html", "utf8");
const load = html.slice(html.indexOf("async function load("), html.indexOf("function tab("));

test("automatic updates leave in-progress report actions intact", async () => {
    let redraws = 0;
    const reason = { value: "Repeated abuse" };
    const list = { querySelectorAll: () => [reason], replaceChildren: () => redraws++ };
    const document = { activeElement: { tagName: "BODY" } };
    const refresh = vm.runInNewContext(load + "\nload", {
        document, handled: false, shown: "", caseBox: x => x, plural: String,
        $: id => id === "list" ? list : {},
        fetch: async () => ({ ok: true, text: async () => "[{}]" })
    });
    await refresh(false);
    assert.equal(redraws, 0);
    reason.value = "";
    document.activeElement.tagName = "SELECT";
    await refresh(false);
    assert.equal(redraws, 0);
    document.activeElement.tagName = "BODY";
    await refresh(false);
    assert.equal(redraws, 1);
    reason.value = "Submitted";
    await refresh(true);
    assert.equal(redraws, 2);
});
