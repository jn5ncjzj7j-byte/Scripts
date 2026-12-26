const SHEET_NAME = "MISG Key Registry";
const HEADERS = ["Key", "HWID", "Status", "Owner", "Created At", "Expires At", "Notes", "Activated At"];
const PLANS = [
  { id: "basic", name: "Basic", months: 1, description: "ทดลองใช้งาน 1 เดือน" },
  { id: "plus", name: "Plus", months: 3, description: "ทดลองใช้งาน 3 เดือน" },
  { id: "ultimate", name: "Ultimate", months: 6, description: "ทดลองใช้งาน 6 เดือน" }
];

function setupKeySheet() {
  const spreadsheet = SpreadsheetApp.getActiveSpreadsheet();
  if (!spreadsheet) throw new Error("Open this script from the Google Sheet, then run setupKeySheet.");
  let sheet = spreadsheet.getSheetByName(SHEET_NAME);
  if (!sheet) sheet = spreadsheet.insertSheet(SHEET_NAME);
  const lastColumn = Math.max(sheet.getLastColumn(), 1);
  const current = sheet.getRange(1, 1, 1, lastColumn).getValues()[0].map(value => String(value).trim());
  if (!current.some(Boolean)) {
    sheet.getRange(1, 1, 1, HEADERS.length).setValues([HEADERS]);
  } else {
    HEADERS.forEach(header => {
      if (!current.includes(header)) {
        sheet.getRange(1, sheet.getLastColumn() + 1).setValue(header);
        current.push(header);
      }
    });
  }
  sheet.setFrozenRows(1);
  return "MISG Key Registry is ready.";
}

function doGet(e) {
  const action = e && e.parameter ? String(e.parameter.action || "") : "";
  if (action === "plans") return output({ ok: true, plans: PLANS });
  return output({ ok: true, service: "MISG Key API", actions: ["plans", "buy", "validate", "resetHwid"] });
}

function doPost(e) {
  let body;
  try {
    body = JSON.parse(e && e.postData && e.postData.contents ? e.postData.contents : "{}");
  } catch (error) {
    return output({ ok: false, error: "Invalid JSON request." });
  }
  const action = String(body.action || "");
  if (action === "buy") return buyKey(body);
  if (action === "validate") return validateKey(body);
  if (action === "resetHwid") return resetHwid(body);
  return output({ ok: false, error: "Unknown action." });
}

function buyKey(body) {
  const plan = PLANS.find(item => item.id === String(body.planId || ""));
  if (!plan) return output({ ok: false, error: "Unknown plan." });
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(10000);
    const sheet = getKeySheet();
    const headers = getHeaders(sheet);
    let key = createKey();
    while (findRow(sheet, headers.Key, key)) key = createKey();
    const row = new Array(sheet.getLastColumn()).fill("");
    row[headers.Key - 1] = key;
    row[headers.Status - 1] = "ACTIVE";
    row[headers.Owner - 1] = String(body.owner || "TEST STORE");
    row[headers["Created At"] - 1] = new Date();
    row[headers.Notes - 1] = "Plan: " + plan.name + "; Duration: " + plan.months + " month(s); test mode";
    sheet.appendRow(row);
    return output({ ok: true, key: key, plan: plan, message: "Test key generated. No payment was taken." });
  } catch (error) {
    return output({ ok: false, error: error.message || "Could not create key." });
  } finally {
    lock.releaseLock();
  }
}

function validateKey(body) {
  const key = String(body.key || "").trim().toUpperCase();
  const hwid = String(body.hwid || "").trim();
  if (!/^MISG-[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$/.test(key) || !hwid || hwid.length > 256) {
    return output({ ok: false, error: "Invalid key or HWID." });
  }
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(10000);
    const sheet = getKeySheet();
    const headers = getHeaders(sheet);
    const rowNumber = findRow(sheet, headers.Key, key);
    if (!rowNumber) return output({ ok: false, error: "Key not found." });
    const row = sheet.getRange(rowNumber, 1, 1, sheet.getLastColumn()).getValues()[0];
    if (String(row[headers.Status - 1] || "").toUpperCase() !== "ACTIVE") {
      return output({ ok: false, error: "Key is disabled or expired." });
    }
    const linkedHwid = String(row[headers.HWID - 1] || "").trim();
    if (linkedHwid && linkedHwid !== hwid) {
      return output({ ok: false, error: "This key is already linked to another device. Reset HWID to move it." });
    }
    const notes = String(row[headers.Notes - 1] || "");
    const monthsMatch = notes.match(/Duration:\s*(\d+)\s*month/i);
    const months = monthsMatch ? Number(monthsMatch[1]) : 1;
    const now = new Date();
    let activatedAt = row[headers["Activated At"] - 1];
    let expiresAt = row[headers["Expires At"] - 1];
    if (!activatedAt) {
      activatedAt = now;
      expiresAt = addMonths(now, months);
      sheet.getRange(rowNumber, headers.HWID).setValue(hwid);
      sheet.getRange(rowNumber, headers["Activated At"]).setValue(activatedAt);
      sheet.getRange(rowNumber, headers["Expires At"]).setValue(expiresAt);
    } else if (!linkedHwid) {
      sheet.getRange(rowNumber, headers.HWID).setValue(hwid);
    }
    if (expiresAt && now.getTime() >= new Date(expiresAt).getTime()) {
      sheet.getRange(rowNumber, headers.Status).setValue("EXPIRED");
      return output({ ok: false, error: "Key expired.", expiresAt: new Date(expiresAt).toISOString() });
    }
    return output({
      ok: true,
      status: "VALID",
      plan: notes.match(/Plan:\s*([^;]+)/i)?.[1] || "Basic",
      expiresAt: new Date(expiresAt).toISOString(),
      hwidLinked: true
    });
  } catch (error) {
    return output({ ok: false, error: error.message || "Key validation failed." });
  } finally {
    lock.releaseLock();
  }
}

function resetHwid(body) {
  const key = String(body.key || "").trim().toUpperCase();
  if (!/^MISG-[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$/.test(key)) {
    return output({ ok: false, error: "Enter a valid MISG key." });
  }
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(10000);
    const sheet = getKeySheet();
    const headers = getHeaders(sheet);
    const rowNumber = findRow(sheet, headers.Key, key);
    if (!rowNumber) return output({ ok: false, error: "Key not found." });
    const status = String(sheet.getRange(rowNumber, headers.Status).getValue() || "").toUpperCase();
    if (status !== "ACTIVE") return output({ ok: false, error: "Only active keys can reset HWID." });
    const previousHwid = String(sheet.getRange(rowNumber, headers.HWID).getValue() || "").trim();
    if (!previousHwid) return output({ ok: true, message: "This key is not linked to a device yet." });
    sheet.getRange(rowNumber, headers.HWID).clearContent();
    return output({ ok: true, message: "HWID reset. The next successful activation will link the new device. Expiration is unchanged." });
  } catch (error) {
    return output({ ok: false, error: error.message || "Could not reset HWID." });
  } finally {
    lock.releaseLock();
  }
}

function getKeySheet() {
  const spreadsheet = SpreadsheetApp.getActiveSpreadsheet();
  if (!spreadsheet) throw new Error("No spreadsheet is linked. Open this script from your key spreadsheet.");
  const sheet = spreadsheet.getSheetByName(SHEET_NAME);
  if (!sheet) throw new Error("Run setupKeySheet() once before using the API.");
  return sheet;
}

function getHeaders(sheet) {
  const values = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  const map = {};
  values.forEach((value, index) => {
    const name = String(value).trim();
    if (name) map[name] = index + 1;
  });
  HEADERS.forEach(name => {
    if (!map[name]) throw new Error("Missing column: " + name + ". Run setupKeySheet() again.");
  });
  return map;
}

function findRow(sheet, column, value) {
  if (sheet.getLastRow() < 2) return 0;
  const found = sheet.getRange(2, column, sheet.getLastRow() - 1, 1)
    .createTextFinder(String(value))
    .matchEntireCell(true)
    .findNext();
  return found ? found.getRow() : 0;
}

function createKey() {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const bytes = Utilities.getUuid().replace(/-/g, "").toUpperCase();
  let raw = "";
  for (let i = 0; i < 12; i++) {
    const value = parseInt(bytes.charAt(i * 2), 16) * 16 + parseInt(bytes.charAt(i * 2 + 1), 16);
    raw += alphabet.charAt(value % alphabet.length);
  }
  return "MISG-" + raw.slice(0, 4) + "-" + raw.slice(4, 8) + "-" + raw.slice(8, 12);
}

function addMonths(date, months) {
  const result = new Date(date.getTime());
  const day = result.getDate();
  result.setDate(1);
  result.setMonth(result.getMonth() + months);
  const lastDay = new Date(result.getFullYear(), result.getMonth() + 1, 0).getDate();
  result.setDate(Math.min(day, lastDay));
  return result;
}

function output(data) {
  return ContentService.createTextOutput(JSON.stringify(data))
    .setMimeType(ContentService.MimeType.JSON);
}
