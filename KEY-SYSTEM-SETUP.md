# MISG Key System

## Included files

- `store/index.html`: dark test store.
- `store/config.js`: Google Apps Script Web App URL for the store.
- `worker.gs`: Google Apps Script API backed by a Google Sheet.
- `MISG-Loader.lua`: validates the key and Roblox account before loading the Hub core.

## Set up Google Sheets and Apps Script

1. Create or open the Google Sheet that will store MISG keys.
2. In that sheet, open **Extensions → Apps Script**.
3. Replace the editor contents with the full contents of `worker.gs` from this repository. The filename in Apps Script can remain `Code.gs`; Google Apps Script does not require the file to be named `worker.gs`.
4. Save the project.
5. Select `setupKeySheet` in the function selector and click **Run** once. Approve the Google permissions. This creates or completes the `MISG Key Registry` tab and its required columns. Existing rows are preserved.
6. Open **Deploy → New deployment**.
7. Select **Web app**. Set **Execute as** to **Me**. Set access to **Anyone** so the Roblox loader and store can call the API.
8. Deploy and copy the Web App URL ending in `/exec`.
9. Replace `YOUR_DEPLOYMENT_ID` in both `store/config.js` and `MISG-Loader.lua` with the deployment URL. Use the complete URL, for example `https://script.google.com/macros/s/DEPLOYMENT_ID/exec`.
10. If you change the Apps Script code later, create a new version through **Deploy → Manage deployments → Edit → New version → Deploy**.

## API actions

- `GET ?action=plans` returns Basic, Plus, and Ultimate.
- `POST` with `{"action":"buy","planId":"basic"}` generates a test key.
- `POST` with `{"action":"validate","key":"MISG-XXXX-XXXX-XXXX","accountId":"RobloxUserId"}` validates and activates a key.

## Test plans

- Basic: 1 month.
- Plus: 3 months.
- Ultimate: 6 months.

Expiration begins at first successful activation. The first Roblox UserId to activate a key is stored in the sheet's `HWID` column for compatibility with the original sheet layout. This is an account binding, not a physical device hardware ID.

## Test-mode limits and security

- The store's Buy button generates test keys and does not charge money.
- Anyone who can access the public test store can generate test keys. Do not use this public endpoint as a paid store.
- The Web App is public so the loader can validate keys. Do not add private secrets to client-side code.
- Google Apps Script ContentService responses and cross-origin browser requests can behave differently across browsers. Verify the deployed store in a browser after setting the URL. The Roblox loader also needs to be tested with the deployed Web App URL.
- This implementation does not process real payments or provide production-grade abuse prevention.

## Run the loader

```lua
getgenv().Key = "MISG-XXXX-XXXX-XXXX"
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/MISG-Loader.lua"))()
```

The original Hub core remains at `1/MisgHubCore.lua`. Both the main loader and the legacy `MisgHub.lua` entry route through key validation.
