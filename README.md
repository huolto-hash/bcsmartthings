# BC Smart Things - Yrityshallintasovellus

## Yleiskuvaus

BC Smart Things on yritysten hallintaan tarkoitettu sovellus, joka toimii Windows-, Android- ja iOS-alustoilla.

## Ominaisuudet

- **Yritysten hallinta**: Useiden yritysten rekisteröinti ja hallinta
- **Henkilöstön hallinta**: Työntekijöiden lisääminen ja roolien määrittely
- **Lomakkeet**: Lomakemallien luonti ja täyttäminen
- **Työt ja huollot**: Työtilausten ja huoltojen seuranta
- **Synkronointi**: Tietojen synkronointi laitteiden välillä

## Käyttöönotto

1. Asenna Flutter SDK
2. Aja `flutter pub get`
3. Aja `flutter create --platforms windows .` (Windows)
4. Aja `flutter run -d windows`

## Projektin rakenne

```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/
│   ├── constants/
│   └── utils/
└── features/
    ├── auth/
    ├── dashboard/
    ├── company/
    ├── employees/
    ├── forms/
    ├── tasks/
    └── settings/
```

## Alustakohtainen pystytys

### Windows
```bash
flutter config --enable-windows-desktop
flutter create --platforms windows .
flutter run -d windows
```

### Android
```bash
flutter run -d android
```

### iOS (macOS)
```bash
flutter run -d ios
```

## Riippuvuudet

- **flutter_riverpod**: Tilahallinta
- **go_router**: Navigointi
- **shared_preferences**: Asetusten tallennus
- **uuid**: Uniikit tunnisteet

## Lisenssi

MIT License
