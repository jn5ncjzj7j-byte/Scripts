const SHEET_NAME = "MISG Key Registry";
const USERS_SHEET_NAME = "MISG Users";
const USERS_HEADERS = ["Username", "Password Hash", "Salt", "Created At", "Status", "Session Token", "Session Expires At"];
const HEADERS = ["Key", "HWID", "Status", "Owner", "Created At", "Expires At", "Notes", "Activated At"];
const PLANS = [
  { id: "basic", name: "Basic", months: 1, description: "ทดลองใช้งาน 1 เดือน" },
  { id: "plus", name: "Plus", months: 3, description: "ทดลองใช้งาน 3 เดือน" },
  { id: "ultimate", name: "Ultimate", months: 6, description: "ทดลองใช้งาน 6 เดือน" }
];

function setupKeySheet() {
  const spreadsheet = getSpreadsheet();
  ensureSheet(spreadsheet, SHEET_NAME, HEADERS);
  ensureSheet(spreadsheet, USERS_SHEET_NAME, USERS_HEADERS);
  return "MISG Key Registry and MISG Users are ready.";
}

function getSpreadsheet() {
  const spreadsheet = SpreadsheetApp.getActiveSpreadsheet();
  if (!spreadsheet) throw new Error("No spreadsheet is linked to this Apps Script project.");
  return spreadsheet;
}

function ensureSheet(spreadsheet, name, headers) {
  let sheet = spreadsheet.getSheetByName(name);
  if (!sheet) sheet = spreadsheet.insertSheet(name);
  const lastColumn = Math.max(sheet.getLastColumn(), 1);
  const current = sheet.getRange(1, 1, 1, lastColumn).getValues()[0].map(value => String(value).trim());
  if (!current.some(Boolean)) {
    sheet.getRange(1, 1, 1, headers.length).setValues([headers]);
  } else {
    headers.forEach(header => {
      if (!current.includes(header)) {
        sheet.getRange(1, sheet.getLastColumn() + 1).setValue(header);
        current.push(header);
      }
    });
  }
  if (sheet.getFrozenRows() !== 1) sheet.setFrozenRows(1);
  return sheet;
}

function doGet(e) {
  const action = e && e.parameter ? String(e.parameter.action || "") : "";
  if (action === "plans") return output({ ok: true, plans: PLANS });
  return output({ ok: true, service: "MISG Key API", actions: ["plans", "buy", "validate", "resetHwid", "register", "login"] });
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
  if (action === "register") return registerUser(body);
  if (action === "login") return loginUser(body);
  if (action === "session") return sessionStatus(body);
  if (action === "logout") return logoutUser(body);
  if (action === "history") return getPurchaseHistory(body);
  return output({ ok: false, error: "Unknown action." });
}

function buyKey(body) {
  const account = getSessionAccount(body.sessionToken);
  if (!account) return output({ ok: false, error: "Please log in again before buying a key." });
  const plan = PLANS.find(item => item.id === String(body.planId || ""));
  if (!plan) return output({ ok: false, error: "Unknown plan." });
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(2000);
    const sheet = getKeySheet();
    const headers = getHeaders(sheet);
    const key = createKey();
    const row = new Array(sheet.getLastColumn()).fill("");
    row[headers.Key - 1] = key;
    row[headers.Status - 1] = "ACTIVE";
    row[headers.Owner - 1] = account.username;
    row[headers["Created At"] - 1] = new Date();
    row[headers.Notes - 1] = "Plan: " + plan.name + "; Duration: " + plan.months + " month(s); test mode";
    sheet.appendRow(row);
    return output({ ok: true, key: key, plan: plan, owner: account.username, message: "Test key generated. No payment was taken." });
  } catch (error) {
    return output({ ok: false, error: error.message || "Could not create key." });
  } finally {
    lock.releaseLock();
  }
}

function validateKey(body) {
  const key = String(body.key || "").trim().toUpperCase();
  const hwid = String(body.hwid || "").trim();
  if (!/^MISG-[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$/.test(key)) {
    return output({ ok: false, error: "Invalid key format. Expected MISG-XXXX-XXXX-XXXX." });
  }
  if (!hwid) {
    return output({ ok: false, error: "Executor HWID was not received. The executor may not expose a supported HWID getter." });
  }
  if (hwid.length > 256) {
    return output({ ok: false, error: "Executor HWID is too long (" + hwid.length + " characters; maximum 256)." });
  }
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(3000);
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

function registerUser(body) {
  const username = String(body.username || "").trim();
  const password = String(body.password || "");
  const confirmPassword = String(body.confirmPassword || "");
  if (!/^[A-Za-z0-9_]{3,20}$/.test(username)) return output({ ok: false, error: "Username must be 3–20 characters using letters, numbers, or underscores." });
  if (password.length < 10 || password.length > 128) return output({ ok: false, error: "Password must be 10–128 characters." });
  if (password !== confirmPassword) return output({ ok: false, error: "Passwords do not match." });
  const salt = Utilities.getUuid() + Utilities.getUuid();
  const hash = hashPasswordV2(password, salt);
  const lock = LockService.getScriptLock();
  try {
    lock.waitLock(2000);
    const sheet = getUsersSheet();
    const headers = getUserHeaders(sheet);
    if (findUsernameRow(sheet, headers.Username, username)) return output({ ok: false, error: "That username is already registered." });
    const row = new Array(sheet.getLastColumn()).fill("");
    row[headers.Username - 1] = username;
    row[headers["Password Hash"] - 1] = hash;
    row[headers.Salt - 1] = salt;
    row[headers["Created At"] - 1] = new Date();
    row[headers.Status - 1] = "ACTIVE";
    sheet.appendRow(row);
    return output({ ok: true, message: "Account created. You can now log in.", username: username });
  } catch (error) {
    return output({ ok: false, error: error.message || "Could not create account." });
  } finally {
    lock.releaseLock();
  }
}

function loginUser(body) {
  const username = String(body.username || "").trim();
  const password = String(body.password || "");
  if (!username || !password) return output({ ok: false, error: "Enter your username and password." });
  try {
    const sheet = getUsersSheet();
    const headers = getUserHeaders(sheet);
    const rowNumber = findUsernameRow(sheet, headers.Username, username);
    if (!rowNumber) return output({ ok: false, error: "Incorrect username or password." });
    const row = sheet.getRange(rowNumber, 1, 1, sheet.getLastColumn()).getValues()[0];
    if (String(row[headers.Status - 1] || "").toUpperCase() !== "ACTIVE") return output({ ok: false, error: "This account is disabled." });
    const salt = String(row[headers.Salt - 1] || "");
    const storedHash = String(row[headers["Password Hash"] - 1] || "");
    const valid = storedHash.startsWith("v2$") ? hashPasswordV2(password, salt) === storedHash : hashPasswordLegacy(password, salt) === storedHash;
    if (!valid) return output({ ok: false, error: "Incorrect username or password." });
    if (!storedHash.startsWith("v2$")) sheet.getRange(rowNumber, headers["Password Hash"]).setValue(hashPasswordV2(password, salt));
    const token = Utilities.getUuid() + Utilities.getUuid();
    const expiresAt = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
    sheet.getRange(rowNumber, headers["Session Token"]).setValue(token);
    sheet.getRange(rowNumber, headers["Session Expires At"]).setValue(expiresAt);
    return output({ ok: true, message: "Login successful.", username: String(row[headers.Username - 1]), sessionToken: token, sessionExpiresAt: expiresAt.toISOString() });
  } catch (error) {
    return output({ ok: false, error: error.message || "Login failed." });
  }
}

function findUsernameRow(sheet, column, username) {
  if (sheet.getLastRow() < 2) return 0;
  const values = sheet.getRange(2, column, sheet.getLastRow() - 1, 1).getValues();
  const target = String(username).trim().toLowerCase();
  const index = values.findIndex(row => String(row[0] || "").trim().toLowerCase() === target);
  return index < 0 ? 0 : index + 2;
}

function getSessionAccount(token) {
  const value = String(token || "").trim();
  if (!value) return null;
  const sheet = getUsersSheet();
  const headers = getUserHeaders(sheet);
  if (sheet.getLastRow() < 2) return null;
  const tokenCell = sheet.getRange(2, headers["Session Token"], sheet.getLastRow() - 1, 1)
    .createTextFinder(value)
    .matchEntireCell(true)
    .findNext();
  if (!tokenCell) return null;
  const row = sheet.getRange(tokenCell.getRow(), 1, 1, sheet.getLastColumn()).getValues()[0];
  const expiry = new Date(row[headers["Session Expires At"] - 1]).getTime();
  if (!expiry || Date.now() >= expiry || String(row[headers.Status - 1] || "").toUpperCase() !== "ACTIVE") return null;
  return { username: String(row[headers.Username - 1]) };
}

function logoutUser(body) {
  const token = String(body.sessionToken || "").trim();
  if (!token) return output({ ok: true });
  const sheet = getUsersSheet();
  const headers = getUserHeaders(sheet);
  if (sheet.getLastRow() >= 2) {
    const rows = sheet.getRange(2, headers["Session Token"], sheet.getLastRow() - 1, 1).getValues();
    const index = rows.findIndex(row => String(row[0] || "") === token);
    if (index >= 0) {
      const rowNumber = index + 2;
      sheet.getRange(rowNumber, headers["Session Token"]).clearContent();
      sheet.getRange(rowNumber, headers["Session Expires At"]).clearContent();
    }
  }
  return output({ ok: true, message: "Logged out." });
}

function sessionStatus(body) {
  const account = getSessionAccount(body.sessionToken);
  if (!account) return output({ ok: false, error: "Session expired. Please log in again." });
  return output({ ok: true, username: account.username });
}

function getPurchaseHistory(body) {
  const account = getSessionAccount(body.sessionToken);
  if (!account) return output({ ok: false, error: "Please log in again to view purchase history." });
  const pageSize = 5;
  const page = Math.max(1, Math.floor(Number(body.page) || 1));
  const sheet = getKeySheet();
  const headers = getHeaders(sheet);
  const items = [];
  if (sheet.getLastRow() >= 2) {
    const rows = sheet.getRange(2, 1, sheet.getLastRow() - 1, sheet.getLastColumn()).getValues();
    for (let i = rows.length - 1; i >= 0; i--) {
      const row = rows[i];
      if (String(row[headers.Owner - 1] || "").trim().toLowerCase() !== account.username.toLowerCase()) continue;
      const notes = String(row[headers.Notes - 1] || "");
      const planName = notes.match(/Plan:\s*([^;]+)/i)?.[1] || "Key";
      items.push({
        key: String(row[headers.Key - 1] || ""),
        status: String(row[headers.Status - 1] || ""),
        plan: planName,
        createdAt: row[headers["Created At"] - 1] ? new Date(row[headers["Created At"] - 1]).toISOString() : "",
        expiresAt: row[headers["Expires At"] - 1] ? new Date(row[headers["Expires At"] - 1]).toISOString() : ""
      });
    }
  }
  const totalPages = Math.max(1, Math.ceil(items.length / pageSize));
  const currentPage = Math.min(page, totalPages);
  return output({
    ok: true,
    username: account.username,
    page: currentPage,
    pageSize: pageSize,
    totalItems: items.length,
    totalPages: totalPages,
    items: items.slice((currentPage - 1) * pageSize, currentPage * pageSize)
  });
}

function getUsersSheet() {
  const spreadsheet = SpreadsheetApp.getActiveSpreadsheet();
  if (!spreadsheet) throw new Error("No spreadsheet is linked.");
  return ensureSheet(spreadsheet, USERS_SHEET_NAME, USERS_HEADERS);
}

function getUserHeaders(sheet) {
  const values = sheet.getRange(1, 1, 1, sheet.getLastColumn()).getValues()[0];
  const map = {};
  values.forEach((value, index) => {
    const name = String(value).trim();
    if (name) map[name] = index + 1;
  });
  USERS_HEADERS.forEach(name => {
    if (!map[name]) throw new Error("Missing user column: " + name + ". Run setupKeySheet() again.");
  });
  return map;
}

function hashPasswordLegacy(password, salt) {
  let value = salt + password;
  for (let i = 0; i < 12000; i++) {
    const digest = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, value, Utilities.Charset.UTF_8);
    value = digest.map(byte => ("0" + ((byte + 256) % 256).toString(16)).slice(-2)).join("");
  }
  return value;
}

function hashPasswordV2(password, salt) {
  let value = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, salt + password, Utilities.Charset.UTF_8);
  for (let i = 0; i < 12000; i++) {
    value = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, value);
  }
  return "v2$" + value.map(byte => ("0" + ((byte + 256) % 256).toString(16)).slice(-2)).join("");
}

function getKeySheet() {
  const spreadsheet = SpreadsheetApp.getActiveSpreadsheet();
  if (!spreadsheet) throw new Error("No spreadsheet is linked. Open this script from your key spreadsheet.");
  return ensureSheet(spreadsheet, SHEET_NAME, HEADERS);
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
