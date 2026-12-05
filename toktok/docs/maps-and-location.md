# Maps and location integration

## Mobile client

The Flutter project includes:
- Google Maps Flutter for the interactive map.
- Geolocator for foreground GPS permission and current-position retrieval.
- A compile-time `GOOGLE_MAPS_API_KEY` switch so the app does not attempt to render a live map when no key is configured.

The Android manifest must include fine/coarse location permissions and the Google Maps API metadata. The CI workflow injects the API key from the GitHub Actions secret `TOKTOK_GOOGLE_MAPS_API_KEY`; it is not committed to source.

## Required Google Cloud setup

1. Create a dedicated Google Cloud project.
2. Enable Maps SDK for Android.
3. Create an Android-restricted API key using the final application ID and signing certificate SHA-1.
4. Add it to GitHub Actions secrets as `TOKTOK_GOOGLE_MAPS_API_KEY`.
5. Configure billing and quotas/alerts; restrict the key to the required API only.
6. Rebuild and test map rendering on physical Android devices.

The final package ID and signing certificate must be fixed before applying Android application restrictions.

## Location permissions

The app requests foreground location only when the user explicitly asks to locate the pickup point. Background location is not requested by this first implementation. Continuous driver tracking while the app is backgrounded requires a separate Android foreground-service design, disclosure, permissions, and battery/network testing before release.

No map key or location coordinates are embedded in this repository.
