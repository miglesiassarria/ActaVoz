# ActaVoz 0.1.0 beta 2

Segunda beta pública para macOS Apple Silicon.

## Novedades

- Icono de aplicación completo (16–1024 px) y logotipo en el README.
- Alta de proveedores guiada: tipo, clave, detección automática de modelos y selector de modelo principal.
- URL de Ollama editable para usar otro host o puerto; OpenAI, Claude y OpenCode Go mantienen URL fija. OpenCode Go usa https://opencode.ai/zen/go/v1.
- Tokens en ~/.ActaVoz/config/proveedores.secretos.json, en texto plano y con permisos 600.
- Configuración trasladada a ~/.ActaVoz/config, con migración desde Application Support.
- Ajustes > Audio: micrófono por defecto, fuentes, idioma, etiquetado «Yo», perfiles y conservación del audio.
- Scroll de Ajustes sin la barra nativa.

## Importante: no está notarizada

La app está firmada ad-hoc. Gatekeeper la rechazará hasta que la autorices manualmente. Sigue INSTALAR.txt.

## Verificación

- 154 pruebas automatizadas.
- Build Debug y Release correctos; AppIcon.icns incluido.
- macOS 27.2.1/arm64; macOS 26 no probado.

## SHA256

1f2491407ec8844498e32606c8f05aa063f27f0a320ecf6d2f228f9b46489c2c
