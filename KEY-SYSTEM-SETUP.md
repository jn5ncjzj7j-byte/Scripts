# MISG Key System

## Included files

- `store/index.html`: key store with a ready-to-copy loader script and HWID reset form.
- `store/config.js`: Google Apps Script Web App URL.
- `worker.gs`: Google Apps Script API backed by a Google Sheet.
- `MISG-Loader.lua`: validates the key and executor device identifier before loading the Hub core.

## Google Sheets and Apps Script setup

1. Open the Google Sheet used for MISG keys.
2. Open **Extensions → Apps Script**.
3. Replace the editor contents with this repository's `worker.gs`. The Apps Script file may remain named `Code.gs`.
4. Save the project. The API now creates the `MISG Key Registry` and `MISG Users` tabs and adds any missing columns automatically when they are first needed. You do not need to run `setupKeySheet()` manually.
5. Deploy as a **Web app**, set **Execute as: Me**, and **Who has access: Anyone**.
6. Use the deployed `/exec` URL in `store/config.js` and `MISG-Loader.lua`.
7. After changing `worker.gs`, copy the updated code into Apps Script, then use **Deploy → Manage deployments → Edit → New version → Deploy**. GitHub changes do not automatically sync to Apps Script unless a deployment workflow is configured.

## API actions

- `GET ?action=plans`: returns the available test plans.
- `POST {"action":"buy","planId":"basic","sessionToken":"..."}`: generates a test key for the authenticated account.\n- `POST {"action":"history","sessionToken":"...","page":1}`: returns that account’s purchase history, with at most five keys per page.
- `POST {"action":"validate","key":"MISG-XXXX-XXXX-XXXX","hwid":"executor-id"}`: activates and validates a key.
- `POST {"action":"resetHwid","key":"MISG-XXXX-XXXX-XXXX"}`: clears the device binding for an active key.

## Plans

- Basic: 1 month.
- Plus: 3 months.
- Ultimate: 6 months.

Expiration begins on first successful activation. Resetting the HWID does not restart or extend the expiration date.

## Device binding

The intended loader reads the executor-provided `gethwid()` or `get_hwid()` value. The first successful activation stores that value in the sheet's `HWID` column. A different value is rejected until HWID is reset.

This is an executor-provided identifier, not a Roblox-issued or independently verified physical hardware ID. Availability and stability depend on the executor. The identifier is sent to the Apps Script endpoint and stored in the key spreadsheet.

## Reset security

The reset endpoint accepts the key as its authorization. Anyone who obtains a key can reset its device binding, so users must keep keys private. Reset only clears the HWID; it does not change the plan, activation date, or expiration date.

## Test-mode limits

- The Buy button creates test keys and does not charge money.
- The public test store allows visitors to generate keys.
- This is a development system, not a real payment or production-grade licensing service.
- Test the deployed web app with a real browser and supported executor before relying on it.

## Loader

```lua
getgenv().Key = "MISG-XXXX-XXXX-XXXX"
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/MISG-Loader.lua"))()
```

The Hub core remains at `1/MisgHubCore.lua`. The legacy `MisgHub.lua` entry also routes through the loader.

## MISG user accounts

The Store has separate Login and Sign up pages. In Purchase History, selecting a key expands its ready-to-copy loader script. Login and registration responses no longer wait for purchase-history rendering before showing the next page. After login, the Login and Sign up navigation buttons are hidden and a Log out button is shown. The browser saves the session token in local storage and checks it with the API after refresh. Sessions expire after seven days; after expiry, the user must log in again. Registration requires username, password, and password confirmation; the server independently checks that both password fields match. Usernames must be 3–20 letters, numbers, or underscores. Passwords must be 10–128 characters.

Accounts are stored in the separate `MISG Users` sheet. Passwords are not stored as plain text; the sheet stores a per-user salt and a derived password hash. New accounts use the optimized `v2# MISG Key System

## Included files

- `store/index.html`: key store with a ready-to-copy loader script and HWID reset form.
- `store/config.js`: Google Apps Script Web App URL.
- `worker.gs`: Google Apps Script API backed by a Google Sheet.
- `MISG-Loader.lua`: validates the key and executor device identifier before loading the Hub core.

## Google Sheets and Apps Script setup

1. Open the Google Sheet used for MISG keys.
2. Open **Extensions → Apps Script**.
3. Replace the editor contents with this repository's `worker.gs`. The Apps Script file may remain named `Code.gs`.
4. Save the project. The API now creates the `MISG Key Registry` and `MISG Users` tabs and adds any missing columns automatically when they are first needed. You do not need to run `setupKeySheet()` manually.
5. Deploy as a **Web app**, set **Execute as: Me**, and **Who has access: Anyone**.
6. Use the deployed `/exec` URL in `store/config.js` and `MISG-Loader.lua`.
7. After changing `worker.gs`, copy the updated code into Apps Script, then use **Deploy → Manage deployments → Edit → New version → Deploy**. GitHub changes do not automatically sync to Apps Script unless a deployment workflow is configured.

## API actions

- `GET ?action=plans`: returns the available test plans.
- `POST {"action":"buy","planId":"basic","sessionToken":"..."}`: generates a test key for the authenticated account.\n- `POST {"action":"history","sessionToken":"...","page":1}`: returns that account’s purchase history, with at most five keys per page.
- `POST {"action":"validate","key":"MISG-XXXX-XXXX-XXXX","hwid":"executor-id"}`: activates and validates a key.
- `POST {"action":"resetHwid","key":"MISG-XXXX-XXXX-XXXX"}`: clears the device binding for an active key.

## Plans

- Basic: 1 month.
- Plus: 3 months.
- Ultimate: 6 months.

Expiration begins on first successful activation. Resetting the HWID does not restart or extend the expiration date.

## Device binding

The intended loader reads the executor-provided `gethwid()` or `get_hwid()` value. The first successful activation stores that value in the sheet's `HWID` column. A different value is rejected until HWID is reset.

This is an executor-provided identifier, not a Roblox-issued or independently verified physical hardware ID. Availability and stability depend on the executor. The identifier is sent to the Apps Script endpoint and stored in the key spreadsheet.

## Reset security

The reset endpoint accepts the key as its authorization. Anyone who obtains a key can reset its device binding, so users must keep keys private. Reset only clears the HWID; it does not change the plan, activation date, or expiration date.

## Test-mode limits

- The Buy button creates test keys and does not charge money.
- The public test store allows visitors to generate keys.
- This is a development system, not a real payment or production-grade licensing service.
- Test the deployed web app with a real browser and supported executor before relying on it.

## Loader

```lua
getgenv().Key = "MISG-XXXX-XXXX-XXXX"
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/MISG-Loader.lua"))()
```

The Hub core remains at `1/MisgHubCore.lua`. The legacy `MisgHub.lua` entry also routes through the loader.

## MISG user accounts

The Store has separate Login and Sign up pages. After login, the Login and Sign up navigation buttons are hidden and a Log out button is shown. The browser saves the session token in local storage and checks it with the API after refresh. Sessions expire after seven days; after expiry, the user must log in again. Registration requires username, password, and password confirmation; the server independently checks that both password fields match. Usernames must be 3–20 letters, numbers, or underscores. Passwords must be 10–128 characters.

 hash format. Existing accounts keep working: their legacy hash is checked at the next successful login and then upgraded to `v2# MISG Key System

## Included files

- `store/index.html`: key store with a ready-to-copy loader script and HWID reset form.
- `store/config.js`: Google Apps Script Web App URL.
- `worker.gs`: Google Apps Script API backed by a Google Sheet.
- `MISG-Loader.lua`: validates the key and executor device identifier before loading the Hub core.

## Google Sheets and Apps Script setup

1. Open the Google Sheet used for MISG keys.
2. Open **Extensions → Apps Script**.
3. Replace the editor contents with this repository's `worker.gs`. The Apps Script file may remain named `Code.gs`.
4. Save the project. The API now creates the `MISG Key Registry` and `MISG Users` tabs and adds any missing columns automatically when they are first needed. You do not need to run `setupKeySheet()` manually.
5. Deploy as a **Web app**, set **Execute as: Me**, and **Who has access: Anyone**.
6. Use the deployed `/exec` URL in `store/config.js` and `MISG-Loader.lua`.
7. After changing `worker.gs`, copy the updated code into Apps Script, then use **Deploy → Manage deployments → Edit → New version → Deploy**. GitHub changes do not automatically sync to Apps Script unless a deployment workflow is configured.

## API actions

- `GET ?action=plans`: returns the available test plans.
- `POST {"action":"buy","planId":"basic","sessionToken":"..."}`: generates a test key for the authenticated account.\n- `POST {"action":"history","sessionToken":"...","page":1}`: returns that account’s purchase history, with at most five keys per page.
- `POST {"action":"validate","key":"MISG-XXXX-XXXX-XXXX","hwid":"executor-id"}`: activates and validates a key.
- `POST {"action":"resetHwid","key":"MISG-XXXX-XXXX-XXXX"}`: clears the device binding for an active key.

## Plans

- Basic: 1 month.
- Plus: 3 months.
- Ultimate: 6 months.

Expiration begins on first successful activation. Resetting the HWID does not restart or extend the expiration date.

## Device binding

The intended loader reads the executor-provided `gethwid()` or `get_hwid()` value. The first successful activation stores that value in the sheet's `HWID` column. A different value is rejected until HWID is reset.

This is an executor-provided identifier, not a Roblox-issued or independently verified physical hardware ID. Availability and stability depend on the executor. The identifier is sent to the Apps Script endpoint and stored in the key spreadsheet.

## Reset security

The reset endpoint accepts the key as its authorization. Anyone who obtains a key can reset its device binding, so users must keep keys private. Reset only clears the HWID; it does not change the plan, activation date, or expiration date.

## Test-mode limits

- The Buy button creates test keys and does not charge money.
- The public test store allows visitors to generate keys.
- This is a development system, not a real payment or production-grade licensing service.
- Test the deployed web app with a real browser and supported executor before relying on it.

## Loader

```lua
getgenv().Key = "MISG-XXXX-XXXX-XXXX"
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/MISG-Loader.lua"))()
```

The Hub core remains at `1/MisgHubCore.lua`. The legacy `MisgHub.lua` entry also routes through the loader.

## MISG user accounts

The Store has separate Login and Sign up pages. After login, the Login and Sign up navigation buttons are hidden and a Log out button is shown. The browser saves the session token in local storage and checks it with the API after refresh. Sessions expire after seven days; after expiry, the user must log in again. Registration requires username, password, and password confirmation; the server independently checks that both password fields match. Usernames must be 3–20 letters, numbers, or underscores. Passwords must be 10–128 characters.

 automatically. The hash still uses 12,000 SHA-256 rounds, but the new format hashes raw digest bytes rather than converting every round to hexadecimal text.

This remains a test account system, not production-grade account security. Browser local storage is accessible to scripts running on the same site, so do not reuse an important password or store sensitive information in this account.


## Running MISG Hub with key verification

The public entry point is `1/1.lua`. Key verification and the map-manager routing table are integrated into this file, so running the hub entry point directly without a key is rejected before a game script starts. The old `1/map.lua` path is now a guard stub.

Set the key before executing the entry point:

```lua
getgenv().Key = "MISG-XXXX-XXXX-XXXX"
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/1/1.lua"))()
```

The entry point checks the key with the MISG API and only continues to the existing loading screen and map manager after the API returns `ok: true`. A failed check is displayed on the terminal screen and the startup is cancelled. The executor must expose a supported HWID getter and HTTP request function. The API validation lock wait is limited to 3 seconds so a busy request fails visibly instead of appearing stuck.
