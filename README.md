# blotpay

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Live chat configuration

Live chat uses tawk.to and is configured in the backend, without an app rebuild.
Deploy the backend and run `python manage.py migrate`, then open Django admin →
**Live chat settings** → **Add** and paste the **Direct Chat Link** from tawk.to
Administration → Chat Widget (`https://tawk.to/chat/PROPERTY_ID/WIDGET_ID`).
Save it. Leaving the field blank disables chat. The app fetches
`GET /v1/live-chat-config/` whenever chat opens, including before login.

Push consent is stored on the device and survives logout, restart, and account
switching. OS notification permissions still apply. Biometric login and transaction
preferences survive ordinary logout; switching accounts clears the previous
account's biometric credentials and PIN. Each account must explicitly enable them.

Regression checks: `flutter test`. Validate actual push delivery and biometric
prompts on physical Android and iOS devices with the production push credentials.
