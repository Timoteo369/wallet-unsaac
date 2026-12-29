# E4 · Control de publicación

| Requisito | Evidencia o impedimento |
|---|---|
| Compilación local | Taller original y complemento ofuscado separados. Firma y estructura verificadas |
| Recursos | Ficha, icono y gráfico preparados. Pendientes capturas reales sintéticas y derechos de uso |
| Privacidad | Borradores listos. Pendientes contacto, URL, eliminación de cuenta, clasificación y revisión de SDK |
| Play | Registro detenido ante USD 25. Sin pago, pista, revisión ni publicación |
| Custodia | El estudiante debe confirmar respaldo externo cifrado del almacén y recuperación de símbolos |
| Dispositivo | Pendientes instalación universal y clima en release |
| Entrega | La alternativa local requiere aceptación docente |

## Comprobación manual del estudiante

Desde la raíz, conectar únicamente el dispositivo autorizado y comprobar `adb devices`. Verificar primero que la firma instalada coincide. Ejecutar
`adb install -r --no-streaming ../evidencias_sesion_10/reto_1/local-x8ibH6Ul/universal.apk`.
Detenerse ante conflicto de firma. Con conexión abrir Billetera, consultar clima de Cusco y verificar respuesta o reintento ante fallo. Para retirar el ensayo buscar exclusivamente «Prueba Release S10» de S/ 20,00. Confirmar que es el ingreso sintético restaurado antes de enviarlo a la papelera. Si hay dudas o cambió el historial, detenerse. Solo con la misma base cotejar el recuento y el saldo con el registro privado del titular. Conservar el contraste en privado.

## E4 · Comprobación por el titular

| N.º | Control | Resultado al cierre local |
|---|---|---|
| 1 | Versión y código | Taller 10.0.0+10. Mantener el código 10 mientras el paquete siga sin subir |
| 2 | Almacén | Existente con permisos 600. Confirmar copia cifrada en soporte externo y recuperación |
| 3 | Propiedades | Exclusión de key.properties y almacén verificada |
| 4 | Firma | Firma release comprobada. Custodia personal pendiente de confirmación |
| 5 | Compilación | Bundle ofuscado del taller y bundle PROD en directorios diferentes |
| 6 | Integridad | Estructura y manifest con bundletool. Certificados contrastados y huellas en privado |
| 7 | Alta en Play | Detenida en el pago. Cuenta de desarrollador sin registrar |
| 8 | Ficha | Textos, icono y gráfico locales. Faltan capturas sintéticas, titular y contacto |
| 9 | Declaraciones | Borradores de privacidad y seguridad. Pendientes eliminación de datos y formularios de consola |
| 10 | Distribución | Pista interna y revisión pendientes. Alternativa local sujeta al docente |
| 11 | Manuales | Usuario y técnico en docs |
| 12 | Demostración | Guion escrito. Grabación y enlace pendientes |
| 13 | Póster | Contenido y QR listos. Pendientes diseño definitivo, impresión y lectura física |
| 14 | Entrega | Confirmar evidencias permitidas, acceso al repositorio y autorización de canal privado |
| 15 | Sustentación | Preguntas de práctica preparadas. Defensa y declaración personal de IA pendientes |

### Instalación manual opcional de los APK finales

Ejecutar desde la raíz del proyecto una vez autorizada la intervención. Los comandos suponen un único teléfono conectado y depuración USB autorizada. No ejecutar sobre un dispositivo de terceros.

```bash
DIR=../evidencias_sesion_10/reto_3/validacion-final10
adb devices -l
adb shell pm path pe.edu.unsaac.wallet_unsaac
adb shell pm path pe.edu.unsaac.wallet_unsaac.dev
ls -lh "$DIR/dev/app.apk" "$DIR/prod/app.apk" "$DIR/prod/universal.apk"
```

Antes de instalar comprobar el espacio, el versionCode y la huella de cualquier paquete que esté presente. Usar el APK existente obtenido por ruta, en un directorio privado, para evitar actualizar con certificado incompatible:

```bash
set -euo pipefail
FIRMA="$HOME/Android/Sdk/build-tools/36.0.0/apksigner"
ACTUAL=$(mktemp -d)
RUTA=$(adb shell pm path pe.edu.unsaac.wallet_unsaac | tr -d '\r' | sed -n 's/^package://p' | head -1)
test -n "$RUTA"
adb pull "$RUTA" "$ACTUAL/base.apk"
adb shell dumpsys package pe.edu.unsaac.wallet_unsaac | grep versionCode
"$FIRMA" verify --print-certs "$ACTUAL/base.apk" | grep 'certificate SHA-256 digest' > "$ACTUAL/actual.txt"
"$FIRMA" verify --print-certs "$DIR/prod/universal.apk" | grep 'certificate SHA-256 digest' > "$ACTUAL/candidato.txt"
test -s "$ACTUAL/actual.txt"
cmp "$ACTUAL/actual.txt" "$ACTUAL/candidato.txt"
```

Si la versión instalada es superior a 10, la firma discrepa o no se puede leer el paquete, detener la actualización de PROD. Usar una única alternativa de producción. El universal del taller descrito antes y el de PROD final comparten identificador. Para comprobar el de PROD y añadir DEV:

```bash
adb install -r --no-streaming "$DIR/prod/universal.apk"
adb install -r --no-streaming "$DIR/dev/app.apk"
adb shell pm list packages | grep wallet_unsaac
```

La opción -r solicita actualización conservando datos. Si ya existe DEV comparar antes también su certificado. Ante cualquier rechazo anotar el diagnóstico y detenerse. Evitar desinstalar, borrar almacenamiento, quitar la firma o forzar downgrade. Revisar el estado después de cerrar y reabrir. La aplicación PROD permanece conectada al proyecto real. Realizar el ejercicio de edición solo en DEV.

### Selección de datos para la defensa

Emplear el modo en memoria con personas inventadas. Comprobar que la fecha del ejemplo no se solapa con datos de demostración. Activar modo privado antes de alternar al entorno conectado. El instructor puede solicitar la instalación local como excepción. Explicar qué parte de la evaluación carece de respaldo de Play incluso si la instalación resulta satisfactoria.
