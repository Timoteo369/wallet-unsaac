# Android aislado · Reto 2

[Workflow](https://github.com/Timoteo369/wallet-unsaac/actions/workflows/android.yml). Un push a las ramas de reto 2, reto 3 y cierre dispara un trabajo Linux de lectura, sin permisos de escritura ni secretos de distribución. La rama del taller queda fuera del disparador. Desde Actions seleccionar Android aislado y filtrar por SHA. Revisar por separado el análisis, la última línea de pruebas, la compilación y la descarga de control-android. Si Actions está desactivado pedir al titular que revise políticas de acciones, cuotas y disponibilidad de la versión fijada del SDK. Antes de habilitar runners facturables requerir autorización.

El clon necesita Flutter 3.50.1, JDK 21, SDK Android 36, Gradle en PATH y red para paquetes. El wrapper se reconstruye en un proyecto vacío y se copia solo el lanzador y JAR porque Git omite ambos. Se conserva gradle-wrapper.properties de Gradle 9.5.0. AGP 9.3.1 y Kotlin 2.4.20 usan destino Java 17. Se mantiene la advertencia sobre migración Kotlin de firebase_core.

En la rama del reto 2 WALLET_CI=true desactiva el plugin Google Services y el define Dart del mismo nombre selecciona los repositorios locales. El clon carece de google-services.json y key.properties. La firma se crea en el runner con alias temporal y vigencia de dos días. CI_PASS existe solo durante la generación. No se requieren GitHub Secrets. Nunca ejecutar el script sobre la copia con firma del estudiante.

El script compara el certificado DER del JKS efímero con el del AAB, verifica JAR y estructura, y comprueba los símbolos. Solo se retiene el control de integridad durante tres días. El runner desechable destruye AAB y símbolos. Archivar símbolos requiere almacenamiento privado autorizado o cifrado con clave de recuperación custodiada aparte. Revisar versiones de acciones y fijar sus SHA antes de una distribución con secretos.

La validación local del reto 2 en una copia del índice sin configuración de distribución pasó análisis y 340 pruebas en el proyecto y produjo un bundle con clave temporal en la copia. El primer intento usó --no-pub después de resolver dependencias de pruebas y registró indebidamente IntegrationTestPlugin en release. Al permitir la resolución de release se corrigió el registro. La conclusión alojada debe comprobarse aparte por SHA.

### Adaptación del reto 3

El pipeline pasa a compilar exclusivamente bundleDevRelease con APP_ENV=dev. WALLET_CI sigue impidiendo solicitar PROD desde el script. Se conserva el flujo de validación de firma temporal y símbolos privados. La versión inicial de CI se puede consultar en sesion-10-reto-2. La ausencia de resultados de la API de GitHub deja la comprobación hospedada pendiente.

### Diagnóstico de la ejecución inicial

[Acciones del reto 2](https://github.com/Timoteo369/wallet-unsaac/actions/runs/52621824178) concluyó con fallo tras 11 min 7 s. El análisis estático y las 340 pruebas pasaron en el runner. Gradle falló en firebase_core:lintVitalAnalyzeRelease con NoSuchMethodError al invocar List.removeLast desde el analizador de documentación Kotlin. No se generó el artefacto de control. El clon local había compilado con JBR 25. El reto 3 eleva el runtime de CI desde Temurin 17 a 21, fija Flutter al JDK seleccionado y conserva los destinos de bytecode en 17. No se desactiva lint ni se excluyen plugins.

## Seguimiento remoto

| Referencia | Registro |
|---|---|
| Reto 2 | [52621824178](https://github.com/Timoteo369/wallet-unsaac/actions/runs/52621824178) · análisis y 340 pruebas correctas. Falló el build remoto en lint |
| Reto 3 | [52624019389](https://github.com/Timoteo369/wallet-unsaac/actions/runs/52624019389) · trabajo lanzado con Temurin 21 y flavor DEV. Ver resultado del runner por SHA |
| Cierre | [Ejecuciones por rama](https://github.com/Timoteo369/wallet-unsaac/actions?query=branch%3Asesion-10-cierre) |

Para verificar una ejecución concreta usar `gh run view ID --repo Timoteo369/wallet-unsaac --json headSha,startedAt,updatedAt,status,conclusion,jobs` y cotejar headSha con el SHA remarcado en la entrega. Consultar la salida final de flutter test en el paso correspondiente. Solo se espera descargar control-android si el trabajo termina correctamente.
