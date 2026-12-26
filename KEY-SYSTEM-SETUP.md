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
4. Save, select `setupKeySheet`, click **Run**, and approve the requested permissions.
5. Deploy as a **Web app**, set **Execute as: Me**, and **Who has access: Anyone**.
6. Use the deployed `/exec` URL in `store/config.js` and `MISG-Loader.lua`.
7. After changing Apps Script code, use **Deploy → Manage deployments → Edit → New version → Deploy**.

## API actions

- `GET ?action=plans`: returns the available test plans.
- `POST {"action":"buy","planId":"basic"}`: generates a test key.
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
