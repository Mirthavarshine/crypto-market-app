# Pulse — Crypto Market App

A Flutter app for live cryptocurrency market data, built on **Binance's public market-data API** (REST + WebSocket). No backend and no API key.

## Features
- **Market:** all active USDT spot pairs with price, 24h change and volume. Search by name or symbol, Gainers/Losers filters, sort by volume / change / price / name, pull-to-refresh, skeleton loading, error and empty states.
- **Coin details:** live price, 24h change, price chart (1D · 7D · 30D · 90D · 1Y) with touch tooltip, 24h market data, 24h range bar, add/remove from watchlist.
- **Statistics:** total volume, trade count, average and volume-weighted change, market breadth, volume share, 24h change distribution, top gainers/losers, highest-volume pairs.
- **Watchlist:** saved on device, live prices, 24h sparklines, swipe to remove with Undo, empty state.
- **Live updates:** one WebSocket stream for all prices, with automatic reconnection and a clear "Reconnecting" state.

> Binance's API does not provide market cap, circulating supply or global dominance. These are shown as unavailable, never estimated.

## Tech
Flutter 3.41 · Dart 3.11 · `flutter_bloc` (Cubit) · `dio` · `web_socket_channel` · `fl_chart` · `shared_preferences` · `google_fonts` · `intl`

## Project structure
```
lib/
├── main.dart, app.dart        Entry point; creates the repository and app-wide Cubits
├── home_shell.dart            Bottom tabs (Market · Statistics · Watchlist)
├── core/                      Network (Dio client, WebSocket), errors, theme, formatters
├── features/
│   ├── market/                data: Ticker model, MarketRepository · presentation: MarketCubit, page, widgets
│   ├── coin_details/          data: Kline, ChartRange · presentation: CoinDetailsCubit, chart, stats
│   ├── statistics/            data: MarketStats (pure calculations) · presentation: page, cards
│   └── watchlist/             data: WatchlistStorage · presentation: WatchlistCubit, page, sparkline
└── shared/widgets/            Reusable UI (cards, headers, tabs, coin avatar, loading/error/empty states)
```

Feature-first, with a data layer (models + one repository, the only code that talks to Binance) and a presentation layer (Cubits + widgets) per feature.
- `MarketCubit` loads all tickers once over REST, then merges live updates from a single WebSocket stream. Market, Statistics and Watchlist all read from it, so no screen fetches prices on its own.
- `CoinDetailsCubit` is scoped to its route and closes its own stream when the screen is popped.

## Binance endpoints
| Purpose | Endpoint |
|---|---|
| All 24h tickers | `GET https://data-api.binance.vision/api/v3/ticker/24hr` |
| One coin's 24h stats | `GET …/api/v3/ticker/24hr?symbol=BTCUSDT` |
| Chart / sparkline | `GET …/api/v3/klines?symbol=BTCUSDT&interval=1h&limit=168` |
| Live prices (all) | `wss://data-stream.binance.vision:443/ws/!miniTicker@arr` |
| Live price (one) | `wss://data-stream.binance.vision:443/ws/btcusdt@miniTicker` |

## Run
```bash
flutter pub get
flutter run            # with an iOS simulator / Android emulator running
```

## Test
```bash
flutter analyze
flutter test                                        # offline unit tests
LIVE=1 flutter test test/live_api_test.dart         # real Binance REST + WebSocket
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_flow_test.dart -d <device-id>   # end-to-end with screenshots
```
