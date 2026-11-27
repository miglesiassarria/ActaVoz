# ADR 0009: Credenciales en archivo local de configuración

- **Estado:** accepted
- **Fecha:** 2026-11-27
- **Spec relacionada:** 0006

## Contexto

La persona usuaria pidió expresamente que los tokens de los proveedores se guarden en la carpeta de configuración de ActaVoz, en texto plano, en lugar del Llavero del Mac.

## Decisión

- Guardar los tokens en proveedores.secretos.json, dentro de ~/Library/Application Support/ActaVoz.
- El archivo se escribe con permisos 0600.
- No se cifra ni se ofusca: es texto plano, tal como se solicitó.
- La aplicación deja de leer y escribir el Llavero para proveedores.
- Los tokens antiguos del Llavero no se migran automáticamente; hay que volver a introducirlos.

## Consecuencias

- Cualquier proceso o persona con acceso a la cuenta del usuario puede leer los tokens.
- Las copias de seguridad de la carpeta de configuración incluirán los tokens.
- Se pierde la protección adicional del Llavero.
- A cambio, la configuración es visible, portable y fácil de inspeccionar.

## Verificación

ProviderTests comprueba que el token se guarda en texto plano, se recupera, se borra y que el archivo tiene permisos 600.
