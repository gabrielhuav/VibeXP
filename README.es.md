# VibeXP

<a href="https://github.com/gabrielhuav"><img src="https://avatars.githubusercontent.com/u/71236850?v=4&amp;s=160" width="84" height="84" alt="Foto de perfil de GitHub de Gabriel Hurtado Avilés" loading="lazy"></a>

**Proyecto de [M. en C. Gabriel Hurtado Avilés](https://github.com/gabrielhuav)** · IPN · ESCOM

<a href="README.md"><img src="https://img.shields.io/badge/English-6F1D46?style=for-the-badge" alt="English" loading="lazy"></a>

Reproductor de música retro para Android, hecho en **Flutter**, que **vibra con los graves de cada canción**. Rehace desde cero el diseño de [PROYECTOReproductorMus](https://github.com/bloodalemin-ctrl/PROYECTOReproductorMus) de [bloodalemin-ctrl](https://github.com/bloodalemin-ctrl) y le agrega vibración con la música.

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.50-116466?style=for-the-badge&amp;logo=flutter&amp;logoColor=white" alt="Flutter 3.50" loading="lazy">
  <img src="https://img.shields.io/badge/Android-7.0%2B-6F1D46?style=for-the-badge&amp;logo=android&amp;logoColor=white" alt="Android 7.0 o superior" loading="lazy">
  <img src="https://img.shields.io/badge/Licencia-MIT-116466?style=for-the-badge" alt="Licencia MIT" loading="lazy">
  <a href="https://github.com/gabrielhuav/VibeXP/raw/apk/VibeXP.apk"><img src="https://img.shields.io/badge/APK-Descargar-6F1D46?style=for-the-badge&amp;logo=githubactions&amp;logoColor=white" alt="Descarga el APK de prueba" loading="lazy"></a>
</p>

<p align="center">
  <img src="docs/screenshots/phone.png" width="200" alt="Modo Celular Clásico" loading="lazy">
  <img src="docs/screenshots/phone-cassette.png" width="200" alt="Modo Celular Clásico con el cassette" loading="lazy">
  <img src="docs/screenshots/desk.png" width="200" alt="Modo Reproductor Clásico de PC" loading="lazy">
  <img src="docs/screenshots/desk-cassette.png" width="200" alt="Modo Reproductor Clásico de PC con el cassette" loading="lazy">
</p>

## Funciones

- **Tu propia música:** eliges canciones del teléfono y se quedan guardadas en la biblioteca.
- **Reproducción en segundo plano** con notificación.
- **Controles:** reproducir, pausar, anterior, siguiente, barra de avance, volumen, aleatorio y repetir una.
- **Modos retro** con el diseño original: *Celular Clásico* (cassette con engranajes que giran, barras de ecualizador, teclas Options y Back) y *Reproductor Clásico de PC* (chasis plateado, disco que gira, título que corre). *Rueda Clásica* y *Gaming* siguen en construcción, como en el original.
- **Vibración con la música:** la app analiza cada canción **antes** de reproducirla, así el teléfono vibra al mismo tiempo que los graves.
- **Ajustes:** vibrar o no, intensidad, desfase para Bluetooth y vibración al tocar botones.
- **Pantalla Acerca de** con los créditos del proyecto original.

## Cómo funciona la vibración

<details>
<summary>Versión corta</summary>

1. Android decodifica la canción y se queda solo con la parte grave del sonido.
2. Dart filtra los **graves (20 a 150 Hz)** y mide su fuerza cada 20 ms.
3. El resultado es un **mapa de vibración** que se guarda en el teléfono, así cada canción se analiza una sola vez.
4. Mientras suena, la app le manda al motor bloques de 6 segundos de ese mapa con fuerza variable (amplitudes de `VibrationEffect`), por eso no hay retraso.
5. El ajuste de **desfase Bluetooth** retrasa la vibración, porque los audífonos inalámbricos tocan el sonido un poco tarde.

Por ahora solo vibra con la app abierta. La música sigue sonando en segundo plano.
</details>

## Compilar

<details>
<summary>Requisitos y comandos</summary>

- Flutter **3.50** (estable) y el SDK de Android.
- Un teléfono con Android 7.0 o superior.

```bash
flutter pub get
flutter test
flutter build apk --release
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`. Está firmado con la llave de depuración: sirve para probar, no para la tienda.

Cada push a `main` también compila el APK en [GitHub Actions](https://github.com/gabrielhuav/VibeXP/actions/workflows/build-apk.yml) y deja el más reciente en la rama `apk`: [descarga VibeXP.apk](https://github.com/gabrielhuav/VibeXP/raw/apk/VibeXP.apk).

Para cambiar el nombre o el identificador de la app, edita solo [`app_identity.properties`](app_identity.properties).
</details>

## Estructura

<details>
<summary>Carpetas principales</summary>

| Carpeta | Qué contiene |
| --- | --- |
| `lib/audio` | Análisis de graves y mapa de vibración (Dart puro, con pruebas) |
| `lib/player` | Reproductor, biblioteca y ajustes |
| `lib/ui` | Pantallas y modos retro |
| `android/.../kotlin` | Motor de vibración, decodificación de audio y etiquetas |
| `test` | Pruebas unitarias y de pantallas |
</details>

## Créditos

- Diseño e idea originales: [PROYECTOReproductorMus](https://github.com/bloodalemin-ctrl/PROYECTOReproductorMus) de [bloodalemin-ctrl](https://github.com/bloodalemin-ctrl), con licencia MIT. VibeXP es una implementación nueva en Flutter; no copia su código y se usa con permiso del autor.
- Los modos retro se inspiran en aparatos clásicos, sin usar nombres de marcas.

## Licencia

[MIT](LICENSE). Copyright © 2026 @gabrielhuav.
