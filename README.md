# Tactical Pixel

A pixel-perfect, information-dense watch face for the **Garmin Instinct 3 Solar** (45 mm / 50 mm),
built with Connect IQ (Monkey C) for the 176×176 monochrome MIP display with its round subscreen.

![Tactical Pixel](docs/screenshot.png)

*Rendered from the project resources with sample data (`tools/render_screenshot.py`).*

## Features

- **Time** in a custom 27×52 seven-segment font, **seconds** updated every second (configurable).
- **Heart rate** in the subscreen, updated every second even in low-power mode.
- **Weather** from [Open-Meteo](https://open-meteo.com) with the built-in Garmin weather as a fallback:
  condition icon, temperature (°C/°F follows the device setting) and a dashed **wind arrow**
  whose pattern encodes the wind strength (thresholds are configurable).
- **Air quality**: US AQI or European AQI value with a 6-segment category scale.
- **Sunset / sunrise**: time left (or event time) and a daylight progress bar, computed on the watch.
- **Moon phase**: 30 icons, one per lunar day, mirrored in the southern hemisphere.
- **Steps** with a goal progress bar, **calories**, **battery** icon and percentage.
- **Heart rate histogram** for the last 1, 2 or 4 hours with min/max labels.
- **Status icons**: Bluetooth, notifications, alarm; a blinking **stealth icon** while the phone is disconnected.
- **On-device settings menu**, so everything is configurable even for a sideloaded watch face.

| Wind arrows (8 directions × 5 strength levels) | Moon by lunar day |
|---|---|
| ![Wind arrows](docs/wind_arrows.png) | ![Moon](docs/moon_days.png) |

## Settings

Available in the on-device menu (hold **MENU** → Watch Face → Tactical Pixel → Customize)
and in Garmin Connect when installed from the Connect IQ Store.

| Setting | Options (default first) |
|---|---|
| Update weather now | Requests weather and air quality at the earliest moment Connect IQ allows (at most one background run per 5 minutes); the sub-label shows the age of the data |
| Seconds | Always · When wrist raised · Hidden |
| Sunset / sunrise | Time left · Event time |
| Below notifications icon | Weather source (O = Open-Meteo, G = Garmin) · Notification count |
| HR graph period | 4 hours · 1 hour · 2 hours |
| HR graph bar value | Average · Maximum |
| Weather update | 30 min · 15 min · 60 min |
| Air quality index | US AQI · European AQI |
| Calm / light / moderate / strong wind below | 1.5 · 5.0 · 10.0 · 15.0 m/s |
| Debug | Off · On (coordinates and weather age in minutes instead of the date; the wind arrow cycles through all 40 variants, one per second) |

### Air quality scale

| US AQI | Segments | Category |
|---|---|---|
| 0–50 | 1 | Good |
| 51–100 | 2 | Moderate |
| 101–150 | 3 | Unhealthy for sensitive groups |
| 151–200 | 4 | Unhealthy |
| 201–300 | 5 | Very unhealthy |
| 301+ | 6 | Hazardous |

European AQI: 0–19 / 20–39 / 40–59 / 60–79 / 80–99 / 100+.

When Open-Meteo has no air quality measurements it reports zeros (PM2.5 = PM10 = 0, AQI 0).
Such a response is ignored: the last real value stays for up to 2 hours, then the row shows `--`.

## Data sources and privacy

- **Weather and air quality**: [Open-Meteo](https://open-meteo.com) (Forecast API and Air Quality API),
  data licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  Requests are made by the background service through the paired phone, every 15–60 minutes.
  Only the coordinates, **rounded to 0.01°** (about 1 km), are sent. No API key, no account, no tracking.
- **Fallback weather**: the built-in Garmin weather from Garmin Connect.
- **Position**: the freshest of the Garmin weather location (follows the phone) and the watch's last GPS fix;
  the location of a past activity is used only when neither is available. Weather requested for another place
  (more than ~10 km away) is ignored and a new request is made right away.
  The watch face never turns on GPS itself.
- **Sun and Moon**: computed on the watch (NOAA sunrise equation, mean synodic month).

## Build

### GitHub Actions (no local SDK needed)

`.github/workflows/build.yml` builds `TacticalPixel.prg` on every push and attaches it as an artifact.
Add these repository secrets (Settings → Secrets and variables → Actions):

| Secret | Purpose |
|---|---|
| `GARMIN_USERNAME`, `GARMIN_PASSWORD` | Garmin account used to download the SDK and the device profile ([connect-iq-sdk-manager-cli](https://github.com/lindell/connect-iq-sdk-manager-cli)). Two-factor authentication must be off; a dedicated account is recommended. |
| `DEVELOPER_KEY_B64` | Optional. Base64 of `developer_key.der`, so every build is signed with the same key. |

Secrets are never printed in the logs. Workflows started from forks do not get the secrets.

### Locally

1. Install the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/), SDK 7.x or newer
   and the **Instinct 3 Solar** device (`instinct3solar45mm`, also used by the 50 mm model).
2. VS Code with the **Monkey C** extension → *Monkey C: Generate a Developer Key* → *Build for Device*, or:
   ```
   monkeyc -d instinct3solar45mm -f monkey.jungle -o bin/TacticalPixel.prg -y developer_key.der
   ```
3. Copy `TacticalPixel.prg` to `GARMIN/APPS/` on the watch over USB.

## Project layout

```
manifest.xml, monkey.jungle
source/              Monkey C sources
  WatchFaceApp.mc      app, background scheduling, settings entry point
  WatchFaceView.mc     drawing, per-second partial updates
  Layout.mc            all screen coordinates
  BackgroundService.mc Open-Meteo weather + air quality requests
  WeatherInfo.mc       weather sources, WMO/Garmin condition mapping, AQI levels
  WindArrow.mc         dashed wind arrow
  HrGraph.mc           heart rate histogram
  SunCalc.mc, MoonPhase.mc, LocationStore.mc, SettingsMenu.mc
resources/           fonts, icons, strings, settings (resources-rus: Russian strings)
tools/               Python + Pillow generators for fonts, icons and docs images
docs/                generated sheets and the screenshot
```

### Tools

| Script | Output |
|---|---|
| `tools/export_fonts.py` | Digit fonts XL / L / M / XS → `resources/fonts/` (checked in CI) |
| `tools/export_icons.py` | All icons → `resources/drawables/` |
| `tools/digit_fonts.py` | Font rules and `docs/digit_fonts.png` |
| `tools/moon_icons.py` | Moon icons by lunar day and `docs/moon_days.png` |
| `tools/wind_arrows_mock.py` | Wind arrow model and `docs/wind_arrows.png` |
| `tools/icons_mock.py` | `docs/icons.png` |
| `tools/render_screenshot.py` | `docs/screenshot.png` |
| `tools/bmfont.py` | BMFont loader and `drawText` emulator used by the screenshot renderer |

## Known limitations

- **Stealth mode** has no API for third-party watch faces. The stealth icon blinks whenever the phone
  is disconnected, which covers stealth mode but also any other disconnect.
- **Per-second updates** in low-power mode are limited by the Garmin power budget. If the budget is exceeded,
  the system stops them and seconds/heart rate update once a minute until the next full redraw.
- Weather and air quality need the paired phone with Garmin Connect.

## License

[MIT](LICENSE). Weather and air quality data © [Open-Meteo](https://open-meteo.com), CC BY 4.0.

Garmin and Instinct are trademarks of Garmin Ltd. or its subsidiaries. This project is not affiliated with
or endorsed by Garmin.
