# ActaVoz

<img src="docs/images/actavoz-logo.png" alt="Logotipo de ActaVoz" width="160">

ActaVoz es una aplicación de notas de reuniones para macOS. Graba micrófono y audio del sistema, transcribe y diariza localmente, y permite consultar, resumir y exportar la sesión.

> **Estado actual:** beta ad-hoc `0.1.0-beta.2`. La app no está notarizada por Apple; consulta [Instalación de la beta](#instalación-de-la-beta).

## Requisitos

- macOS 26 o posterior (probado en macOS 27.2.1/arm64).
- Apple Silicon.
- Xcode con SDK de macOS 26 o posterior (probado con Xcode 27.2).
- Conexión a Internet la primera vez que Xcode resuelva el paquete **FluidAudio 0.18.4**.
- No hace falta cuenta de Apple Developer para compilar en local: el proyecto usa firma **ad-hoc** por defecto.

## Abrir el proyecto

```bash
git clone https://github.com/miglesiassarria/ActaVoz.git
cd ActaVoz
open ActaVoz/ActaVoz.xcodeproj
```

En Xcode selecciona el esquema **ActaVoz** y el destino **My Mac**.

## Compilar desde Xcode

1. Abre `ActaVoz/ActaVoz.xcodeproj`.
2. Selecciona el esquema **ActaVoz**.
3. Pulsa `Cmd+B` o **Product → Build**.
4. Para localizar el resultado: **Product → Show Build Folder in Finder**.

La ruta habitual es:

```text
~/Library/Developer/Xcode/DerivedData/ActaVoz-<hash>/Build/Products/Debug/ActaVoz.app
```

El `<hash>` depende de Xcode. Para obtener la ruta exacta:

```bash
xcodebuild -project ActaVoz/ActaVoz.xcodeproj -scheme ActaVoz -configuration Debug -showBuildSettings 2>/dev/null | grep -E "BUILT_PRODUCTS_DIR|FULL_PRODUCT_NAME"
```

## Compilar desde terminal

Desde la raíz del repositorio. La compilación **Debug** deja el resultado dentro de `build/AppDerived`:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project ActaVoz/ActaVoz.xcodeproj \
  -scheme ActaVoz \
  -configuration Debug \
  -derivedDataPath build/AppDerived \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGN_IDENTITY="-" CODE_SIGN_STYLE=Manual \
  CODE_SIGNING_REQUIRED=YES CODE_SIGNING_ALLOWED=YES \
  DEVELOPMENT_TEAM="" \
  build
```

Resultado:

```text
build/AppDerived/Build/Products/Debug/ActaVoz.app
```

Para **Release**:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project ActaVoz/ActaVoz.xcodeproj \
  -scheme ActaVoz \
  -configuration Release \
  -derivedDataPath build/ReleaseDerived \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGN_IDENTITY="-" CODE_SIGN_STYLE=Manual \
  CODE_SIGNING_REQUIRED=YES CODE_SIGNING_ALLOWED=YES \
  DEVELOPMENT_TEAM="" \
  build
```

Resultado:

```text
build/ReleaseDerived/Build/Products/Release/ActaVoz.app
```

### Dónde se coloca el compilado

| Compilación | Comando | Ruta de la app |
| --- | --- | --- |
| Xcode, Debug | `Cmd+B` | `~/Library/Developer/Xcode/DerivedData/ActaVoz-<hash>/Build/Products/Debug/ActaVoz.app` |
| Terminal, Debug | `-derivedDataPath build/AppDerived` | `build/AppDerived/Build/Products/Debug/ActaVoz.app` |
| Terminal, Release | `-derivedDataPath build/ReleaseDerived` | `build/ReleaseDerived/Build/Products/Release/ActaVoz.app` |

`build/` es local y no se versiona. Puedes borrarlo para forzar una compilación limpia.

## Ejecutar la app compilada

```bash
open build/AppDerived/Build/Products/Debug/ActaVoz.app
```

La primera vez macOS pedirá permisos de micrófono y audio del sistema.

## Pruebas

El núcleo `ActaVozCore` se prueba con:

```bash
./scripts/test-core.sh
```

El script usa `build/spm` como directorio de trabajo de SwiftPM y no escribe en rutas externas al repositorio.

## Empaquetar

Para generar una carpeta y un ZIP ad-hoc sin publicar:

```bash
./scripts/package-local.sh mi-version
```

Salida:

```text
build/releases/mi-version/ActaVoz.app
build/releases/mi-version/ActaVoz-mi-version-macos-arm64.zip
build/releases/mi-version/SHA256SUMS
```

Para generar el DMG de la beta ad-hoc:

```bash
./scripts/quality/release-adhoc.sh 0.1.0-beta.2
```

Salida: `build/ActaVoz-0.1.0-beta.2.dmg` y su `.sha256`.

## Configuración local y credenciales

La configuración se guarda en:

```text
~/.ActaVoz/config/
```

Archivos principales:

| Archivo | Contenido |
| --- | --- |
| `config.json` | Ajustes generales |
| `proveedores.json` | Conexiones, URLs y modelos; sin tokens |
| `proveedores.secretos.json` | Tokens en texto plano, permisos 600 |
| `plantillas.json` | Plantillas de resumen |
| `perfiles.json` | Perfiles de voz |

> **Aviso:** los tokens de `proveedores.secretos.json` no están cifrados. Cualquiera con acceso a tu cuenta o a una copia de seguridad de esta carpeta puede leerlos.

## Ajustes por defecto

En **Ajustes → Audio** puedes fijar los valores con los que se abre **Nueva nota**:

- micrófono concreto o el predeterminado del sistema;
- incluir micrófono y audio del sistema;
- idioma por defecto;
- etiquetar el micrófono como «Yo»;
- guardar perfiles de voz;
- política de conservación del audio.

Cada sesión puede cambiar esos valores antes de empezar. La configuración se guarda en `config.json` dentro de `~/.ActaVoz/config/`.

## Firma y distribución

El proyecto compila con firma **ad-hoc** (`CODE_SIGN_IDENTITY = "-"`). No requiere certificado ni cuenta de Apple. Para publicar una versión notarizada haría falta un **Developer ID Application** y credenciales de notarización; no están configurados.

### Instalación de la beta

La release oficial es una **prerelease** y no está notarizada. Gatekeeper la bloqueará hasta que la autorices:

1. Abre el DMG y arrastra `ActaVoz.app` a **Aplicaciones**.
2. Intenta abrirla; macOS mostrará el bloqueo.
3. Ve a **Ajustes del Sistema → Privacidad y seguridad** y pulsa **Abrir igualmente**.
4. Alternativa de terminal, solo si confías en el archivo:

```bash
xattr -dr com.apple.quarantine /Applications/ActaVoz.app
```

5. Vuelve a abrirla y concede los permisos.

La firma ad-hoc puede cambiar entre compilaciones y hacer que macOS vuelva a pedir permisos. Comprueba siempre el SHA256 publicado en la release.

## Estructura del repositorio

```text
ActaVoz/
  ActaVoz.xcodeproj/       Proyecto Xcode
  ActaVoz/                 Código de la app SwiftUI
  ActaVozCore/             Paquete Swift del núcleo y pruebas
docs/                      SDD, ADR y evidencia
specs/                     Especificaciones por unidad
scripts/                   Pruebas, validación y empaquetado
build/                     Artefactos locales (no versionado)
```

## Documentación

- [Arquitectura y SDD](docs/sdd.md)
- [Verificación](docs/verification.md)
- [Especificaciones](specs/README.md)
- [Evidencia de la beta](docs/evidencia/0011/README.md)
- [Release beta](https://github.com/miglesiassarria/ActaVoz/releases/tag/v0.1.0-beta.2)

## Límites conocidos

- macOS 26 no se ha probado en hardware real; la evidencia es macOS 27.2.1/arm64.
- La beta no está notarizada.
- La calidad semántica de resúmenes y la atribución de voces solapadas requieren más evaluación.
- La firma ad-hoc no garantiza identidad de desarrollador ni permisos TCC estables entre builds.
