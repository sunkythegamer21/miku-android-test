# Port a Android

## Cómo generar el APK

**GitHub Actions (recomendado):** pestaña *Actions* → *Android Build* → *Run workflow*.
El APK firmado queda como artefacto `Miku-Android`. También se ejecuta solo en cada push a `android-port`.

**Local** (Haxe 4.2.5, lime 8.0.1, openfl 9.2.1, flixel 4.11.0, Android SDK 29 + NDK r21e, JDK 11):

```
haxelib run lime setup android
haxelib run lime build android -release -arm64
```

Para probar los controles táctiles en escritorio: `haxelib run lime test windows -DMOBILE_UI`.

## Controles táctiles (`source/touch/`)

Los botones envían eventos de teclado reales (flechas, Enter, Esc), así que PlayState y todos los menús
funcionan sin cambios.

- **En partida:** *Hitbox* (4 carriles a pantalla completa) o 4 botones, más un botón de pausa arriba a la derecha.
- **En menús:** D-pad + A (aceptar) / B (atrás).
- **Ajustes:** Opciones → *Mobile Controls*: estilo, opacidad, alto del hitbox, tamaño de botones,
  vibración, mostrar/ocultar el pad de menús, lado del pad, y una pantalla para probar el layout.

## Cambios en el código existente

| Archivo | Cambio |
| --- | --- |
| `Project.xml` | sección Android, define `MOBILE_UI`, `no-traces` en móvil, `extension-webm`/`polymod` solo en escritorio, sin videos en el APK |
| `Main.hx` | contador de FPS también en móvil (PlayState lo lee), inicia la capa táctil |
| `MP4Handler.hx` | VLC solo en escritorio; en móvil se omiten los videos y se continúa |
| `TitleState.hx` | `resetGame()` solo en html5 (en móvil provocaba un bucle) y sin crear `assets/replays` |
| `PlayState`, `PauseSubState`, `Paths`, `Replay`, `ResultsScreen`, `LoadReplayState`, `Note` | `#if sys` / `#if cpp` pasan a `#if desktop` (los assets van dentro del APK, no hay sistema de archivos) |
| `KadeEngineData.hx` | límite de FPS por defecto 60 en móvil |
| `MikuOptions.hx` | "Change Binds" se sustituye por "Mobile Controls" en móvil |

## Limitaciones conocidas

- **Videos** (`evdial`, `fakecutscene`, `creditsend`): se omiten en Android. Hace falta un backend de video móvil.
- Replays, archivos StepMania y el offset por canción siguen siendo solo de escritorio.
- El workflow compila solo `arm64`.
- Las versiones de las librerías están fijadas a mano y el port **no se ha compilado todavía**:
  si el primer build falla, el log de Actions dirá qué ajustar.
