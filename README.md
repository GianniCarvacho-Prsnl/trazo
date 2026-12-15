# Trazo

Trazo es una aplicación de la barra de menús para **macOS 14 o posterior**. Selecciona un área, añade anotaciones y copia o guarda la imagen. Las capturas se procesan en tu Mac.

## Demo

Selecciona un área, añade tus anotaciones y guarda el resultado. Esta demostración de 14 segundos utiliza la imagen de prueba incluida en el editor.

https://github.com/user-attachments/assets/3334487e-a7f3-45ef-a352-12271614372d

[Descargar video en MP4](docs/media/trazo-demo.mp4) · [Montaje editable con HyperFrames](docs/video/README.md)

## Funciones

- Selección rectangular ajustable, con dimensiones en píxeles.
- Lápiz, resaltador, flechas, líneas, rectángulos, elipses y texto.
- Cinco colores y un deslizador horizontal de grosor de 2 a 7 pt.
- Deshacer y rehacer.
- Copia al portapapeles en PNG/TIFF y guardado local en PNG.
- Activación desde la barra de menús o con **⌘⇧2**.
- Prueba del editor con una imagen sintética, sin capturar la pantalla.

## Descargar

**[Descargar Trazo 0.2.0 para Mac (DMG)](https://github.com/GianniCarvacho-Prsnl/trazo/releases/download/v0.2.0/Trazo-v0.2.0-macos-universal.dmg)** · [ZIP](https://github.com/GianniCarvacho-Prsnl/trazo/releases/download/v0.2.0/Trazo-v0.2.0-macos-universal.zip) · [Notas y archivos de verificación](https://github.com/GianniCarvacho-Prsnl/trazo/releases/tag/v0.2.0)

Ambos paquetes son universales para Apple Silicon e Intel con macOS 14 o posterior.

1. Abre el DMG y arrastra **Trazo** a **Aplicaciones**. Expulsa el disco y abre la app desde **Aplicaciones**. Si descargaste el ZIP, descomprímelo y mueve **Trazo.app** a la misma carpeta.
2. Los paquetes de prueba con firma local carecen de notarización. Si macOS bloquea la primera apertura y confías en el origen de la descarga, consulta la [guía de Apple](https://support.apple.com/es-cl/guide/mac-help/mh40617/mac).
3. Pulsa **Nueva captura** y concede a Trazo el permiso de grabación de pantalla. Si macOS pide cerrar y volver a abrir la app, acepta y repite la captura.

## Compilar y abrir

Necesitas macOS 14+ y Xcode con Swift 6 (Xcode 16 o posterior). El proyecto usa Swift Package Manager y los frameworks de macOS, sin dependencias de terceros.

```sh
bash scripts/build-app.sh
open build/Trazo.app
```

Este comando genera `build/Trazo.app` para la arquitectura de tu Mac con firma local. Para comprobar la versión instalada, abre el menú de Trazo y elige **Acerca de Trazo**.

## Preparar una distribución

Ejecuta desde la raíz del proyecto:

```sh
bash scripts/package-release.sh
```

El script compila para Apple Silicon e Intel, genera `build/universal/Trazo.app` y verifica ambas arquitecturas. En `build/releases/` deja un DMG de solo lectura con un enlace a Aplicaciones, un ZIP y sus archivos SHA-256. Para empaquetar la copia local de `build/Trazo.app` usa `--skip-build` después de compilarla.

Para verificar una descarga, guarda el paquete y su archivo `.sha256` en la misma carpeta. Por ejemplo, para el DMG de la versión 0.2.0:

```sh
shasum -a 256 -c Trazo-v0.2.0-macos-universal.dmg.sha256
```

La firma predeterminada es ad hoc. Para firmar la app y el DMG con un certificado de distribución, configura `TRAZO_SIGN_IDENTITY` con el nombre de tu identidad **Developer ID Application** en el llavero. La [notarización de Apple](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) se realiza por separado. Si adjuntas el comprobante de notarización al DMG, vuelve a calcular su SHA-256 antes de publicarlo.

## Probar Trazo

1. Pulsa **Probar editor** para usar la imagen de ejemplo, o **Nueva captura** para capturar la pantalla.
2. Arrastra para seleccionar un área en una pantalla.
3. Escoge una herramienta y dibuja dentro del recorte. Con Texto, haz clic, escribe y pulsa Enter.
4. Usa **Copiar** o **Guardar**. Escape cierra la captura; dentro de un campo de texto, descarta primero ese texto.

Después de copiar, pulsa **Cerrar y no volver a mostrar al copiar** si prefieres que las próximas capturas vayan directamente al portapapeles. Trazo recuerda la opción al reiniciar.

La captura real necesita el permiso de **Grabación de pantalla** de macOS para Trazo. La app explica cómo abrir Ajustes del Sistema si el permiso está denegado. Después de concederlo, macOS puede requerir cerrar y volver a abrir Trazo. Las imágenes se procesan localmente.

Al soltar el mouse queda activa **Selección**. Arrastra el interior para mover el recorte o una esquina para cambiar su tamaño. Si ya elegiste otra herramienta, pulsa **V** para volver a Selección. Las anotaciones permanecen sobre la captura congelada mientras cambia el recorte. Si hay varias pantallas, selecciona un área dentro de una; las selecciones que cruzan monitores no están implementadas.

## Atajos del editor

| Acción | Atajo |
| --- | --- |
| Selección / Lápiz / Resaltador | V / P / H |
| Flecha / Línea / Rectángulo / Elipse / Texto | A / L / R / O / T |
| Copiar la selección / Guardar | ⌘C / ⌘S |
| Deshacer / Rehacer | ⌘Z / ⇧⌘Z |
| Cerrar captura | Esc |

Mientras editas texto, los comandos de edición actúan sobre el texto; pulsa Enter para incorporarlo a la imagen. El atajo global ⌘⇧2 depende de que otra aplicación no lo haya registrado. La ventana inicial avisa si está ocupado; siempre puedes usar el menú de Trazo.

## Verificación

```sh
bash scripts/test.sh
```

Ocho pruebas comprueban recortes, inversión del eje vertical, escalas de píxeles, composición de anotaciones, exportación PNG y el historial de deshacer/rehacer. El flujo de integración continua también monta el DMG y comprueba la firma, las arquitecturas, el enlace a Aplicaciones y las sumas SHA-256. Ver [validación y límites](docs/validacion.md).

## Estructura

- `Sources/CaptureCore`: geometría, datos de anotaciones, historial y composición/exportación.
- `Sources/Trazo`: aplicación AppKit, captura con ScreenCaptureKit, editor y barra de menús.
- `Tests/CaptureCoreTests`: pruebas de las conversiones y exportación.
- `Resources/Info.plist`: identidad y requisitos de la app.

El código está bajo [MIT](LICENSE). Los símbolos de interfaz se obtienen de las APIs del sistema.
