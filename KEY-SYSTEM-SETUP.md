# MISG Key System

## What is included

- `store/index.html`: dark test store with Buy buttons and generated-key display.
- `store/config.js`: website API address.
- `key-system/worker.js`: Cloudflare Worker API.
- `MISG-Loader.lua`: Roblox-side key validation, then loads the existing `MisgHub.lua`.

## Deploy the API

1. Create a Cloudflare Worker and paste in `key-system/worker.js`.
2. Create a Cloudflare KV namespace.
3. In Worker Settings → Bindings, add a KV Namespace binding named `KEYS` and select that namespace.
4. Deploy the Worker.
5. Copy the Worker URL into `store/config.js` as `apiBaseUrl`.
6. Also replace `ApiUrl` in `MISG-Loader.lua` with the Worker URL plus `/api/validate`.

The Worker provides:
- `GET /api/plans`
- `POST /api/buy` with `{"planId":"basic"}`
- `POST /api/validate` with `{"key":"MISG-XXXX-XXXX-XXXX","accountId":"RobloxUserId"}`

## Test plans

The demo plans are configured in `DEFAULT_PLANS` in `key-system/worker.js`:
- Basic: 1 month
- Plus: 3 months
- Ultimate: 6 months

Change these values before deployment if you want different durations. Expiration begins on first successful activation, not when the demo key is generated.

## Run the loader

Set the key, then run:

```lua
getgenv().Key = "MISG-XXXX-XXXX-XXXX"
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/jn5ncjzj7j-byte/Scripts@main/MISG-Loader.lua"))()
```

The key is bound to the first Roblox account that activates it. This implementation uses the Roblox UserId rather than collecting a device hardware identifier.

## Important test-mode limits

- The Buy button does not charge money.
- Anyone who can access the demo store can generate test keys.
- This is not production payment infrastructure.
- Protect the Worker with rate limits and an admin-only key-management route before any public paid launch.
- The existing `MisgHub.lua` remains unchanged; direct execution of that old URL does not run the new key check. Use `MISG-Loader.lua` as the entry point.
