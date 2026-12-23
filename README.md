<div align="center">

<img src="assets/images/logo.png" width="130" alt="Swarna Manager logo">

# Swarna Manager

**Jewellery shop, simplified.**

Orders, stock, sales, payments and expenses for a gold shop, all in one mobile app.

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Provider](https://img.shields.io/badge/State-Provider-E4575C)
![Dio](https://img.shields.io/badge/API-Dio-5B2A86)
![Android](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white)
![iOS](https://img.shields.io/badge/iOS-000000?logo=apple&logoColor=white)
![Version](https://img.shields.io/badge/version-1.0.0-D4A537)

</div>

<table>
  <tr>
    <td><img src="docs/screenshots/dashboard.jpg" width="250" alt="Dashboard with total due and monthly numbers"></td>
    <td><img src="docs/screenshots/order.jpg" width="250" alt="Order details with status and payments"></td>
    <td><img src="docs/screenshots/stock.jpg" width="250" alt="Stock list with photos and weights"></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/sale.jpg" width="250" alt="New sale form"></td>
    <td><img src="docs/screenshots/expenses.jpg" width="250" alt="Monthly expenses grouped by day"></td>
    <td><img src="docs/screenshots/more.jpg" width="250" alt="More menu"></td>
  </tr>
</table>

<p align="center"><sub>Screens show sample data.</sub></p>

## Why Swarna Manager?

Gold shops in Bangladesh weigh in **Vori, Ana, Roti and Point**, take advances on custom orders, and collect the rest later. Swarna Manager is built around that way of working. Enter the weight and the price per Vori, and it works out the grams, the gold price, the total and the due.

## Features

### 📊 Dashboard
- Today's sales, monthly sales, orders, expenses and collection
- Total due, split into orders and sales
- One-tap shortcuts for a new order, sale, expense or stock item

### 💍 Custom orders
- Several ornaments in one order, each with its own karat, weight, price and making charge
- Discount, advance payment and delivery date
- Status from **Pending** to **Processing**, **Ready** and **Delivered**
- Fully paid orders lock, so the bill cannot be changed later

### 📦 Stock
- Ready-made ornaments with photo, karat, weight and quantity
- See what is available, what is sold and the total weight in the shop

### 🛒 Sales
- Pick items straight from stock, and the quantity goes down by itself
- Full or partial payment, for saved or walk-in customers
- Sales history with search, filters and date range

### 💳 Payments and memo
- Cash, bKash, Nagad, bank and card
- Payment history on every order and sale
- Print the memo or share it as a PDF with your logo, contact details and terms

### 👥 Customers
- Contact details, orders, sales and due amount in one place

### 🧾 Expenses
- Quick picks for common costs
- Monthly view grouped by day, with totals

### 📁 Documents
- Keep the trade licence, certificates and other papers together
- Expiry badges, and a trash to restore deleted files

### 🔐 Account
- Sign up with an email code, and reset a forgotten password
- Log out from one device or from all of them

## How it works

1. **Register** and confirm your email.
2. **Set up your shop** with a logo, address and memo terms.
3. **Add stock**, or take a **custom order**.
4. **Sell**, collect payments and print the memo.
5. **Check the dashboard** to see how the shop is doing.

## Under the hood

```mermaid
flowchart LR
  A[Screens] --> B[Providers] --> C[Services] --> D[ApiClient with Dio] --> E[REST API]
```

### State management: Provider
- Each module has its own `ChangeNotifier`, such as `OrderProvider`, `SaleProvider` and `StockProvider`.
- Screens watch a provider and rebuild when its data changes.
- Linked modules stay in sync. A new sale also refreshes the stock, customers and dashboard.
- Order, sale and customer lists share one `PagedProvider` for search and infinite scroll.

### API calls: Dio
- All requests go through one shared `ApiClient`, built on Dio.
- An interceptor adds the login token to requests, and the token is kept in secure storage.
- If the session expires, the app returns to the login screen.
- Timeouts and server errors become one `ApiException` type, so screens can show a clear message.
- Photos and documents are sent as multipart uploads.

### Project structure

```text
lib/
├── core/       API client, storage, theme, weight and price maths
├── models/     Data from the API
├── services/   API calls for each module
├── providers/  App state for each module
├── screens/    App pages
├── widgets/    Shared UI parts
└── invoice/    PDF memo
```

## Run the app

You need [Flutter](https://docs.flutter.dev/get-started/install) and the Swarna Manager server, which is not part of this repository.

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://YOUR_SERVER/api/
```

Before a release build, set your server address as `liveBaseUrl` in `lib/core/config.dart`. It must end with a slash.

```bash
flutter build apk --release
```

## Built with

| Purpose | Package |
|---|---|
| State management | `provider` |
| API calls | `dio` |
| Login token storage | `flutter_secure_storage` |
| PDF memo and printing | `pdf`, `printing` |
| Photos and files | `image_picker`, `file_picker`, `cached_network_image` |
