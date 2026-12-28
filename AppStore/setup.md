# App Store Connect setup for PICTA 4.1

## 1. App ID

In Certificates, IDs & Profiles, open `emre.PICTA` and turn on **Game Center** and **iCloud** (key-value storage only, no CloudKit container).

## 2. Price

Free, with no in-app purchases. The two paid packs planned for a later update are on the `packs` branch, with their products listed in that branch's copy of this file.

## 3. Game Center achievements

For each: Hidden **No**, Achievable More Than Once **No**. Add an English localization with the name, the description (for both the pre-earned and earned text) and the image from `AppStore/achievements/`. The IDs can't be changed later.

| Achievement ID | Name | Points | Description | Image |
|---|---|---|---|---|
| `picta.first_mosaic` | First Tesserae | 10 | Solve a level. | `first_mosaic.png` |
| `picta.solve_10` | Apprentice | 20 | Solve 10 levels. | `solve_10.png` |
| `picta.solve_50` | Mosaicist | 50 | Solve 50 levels. | `solve_50.png` |
| `picta.solve_all` | Pride of Rome | 100 | Solve all 100 Roman levels. | `solve_all.png` |
| `picta.collection_1` | Collector | 30 | Finish a collection. | `collection_1.png` |
| `picta.collection_5` | Curator | 50 | Finish five collections. | `collection_5.png` |
| `picta.flawless_1` | Flawless | 10 | Earn three stars on a level. | `flawless_1.png` |
| `picta.stars_150` | Stargazer | 50 | Earn 150 stars. | `stars_150.png` |
| `picta.flawless_100` | Perfectionist | 100 | Earn three stars on 100 levels. | `flawless_100.png` |
| `picta.swift` | Swift as Mercury | 40 | Solve a level at least 10 wide in under two minutes. | `swift.png` |
| `picta.grand_design` | Grand Design | 40 | Earn three stars on a 15×15 level. | `grand_design.png` |
| `picta.daily_1` | Carpe Diem | 10 | Solve a daily mosaic. | `daily_1.png` |
| `picta.streak_7` | Seven Hills | 40 | Solve the daily mosaic seven days in a row. | `streak_7.png` |
| `picta.daily_30` | Creature of Habit | 50 | Solve 30 daily mosaics. | `daily_30.png` |

Then turn on Game Center for the version and add all 14.

## 4. App Privacy

The app sends nothing to the developer. Progress goes to the player's own iCloud account, and achievements go to Apple's Game Center.

The answer is **Data Not Collected**. The privacy policy link is `https://james-hepburn.github.io/picta/privacy.html`, and the support link is `https://james-hepburn.github.io/picta/support.html`. The pages are in `site/`.

## Adding levels later

Add them to `PICTA/Levels.txt`, update the counts in the tests and run them. They flag any level that needs a guess.
