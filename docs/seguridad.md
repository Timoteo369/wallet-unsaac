# Seguridad y revisión D5 · Sesión 09

Alcance: inspección estática local de reglas, aplicación y archivos Git.
La inspección inicial fue local. El despliegue posterior del autor y la comparación manual se documentan al final.

| Control | Evidencia y acción |
| --- | --- |
| Aislamiento | owns(uid) exige sesión y coincidencia con la ruta. Transacciones con campos permitidos, monto numérico positivo acotado, tipo y fecha validados. Auditoría y restauración restringidas. Se deniega el borrado físico. |
| Perfil | En la versión publicada el propietario podía escribir su documento de usuario. Revisar el esquema de campos del perfil antes de confiar en atributos de autorización. |
| Configuración | firebase_options.dart identifica la app Android. La clave cliente Firebase es configuración pública del SDK. Ver evidencia posterior de restricciones al final. .gitignore excluye configuración nativa, cuentas de servicio y firma privada. |
| Identidad | AuthBloc escucha la sesión, gestiona salida y pérdida de acceso. GoRouter protege el panel y el BLoC financiero cambia de usuario cancelando el flujo anterior. El simulador de integración inyecta repositorios, nunca credenciales de producción. |
| REST | ApiConfig lee definiciones de compilación. HTTPS, tiempo límite, errores tipados y reintentos limitados. GitHub restringe destino y redirecciones. Revisar siempre el destino de cualquier URL configurable antes de inyectar una clave. |
| Privacidad | El panel oculta gráficos e importes. El CSV confirmado usa categorías y totales filtrados. El contenido ya copiado sobrevive al cambio de privacidad y puede sincronizarse. Evitar etiquetas personales y reemplazar la copia por texto inocuo. |
| Registros | No se identificó impresión de la autorización en el flujo revisado. Revisar capturas y retirar rutas, correos y datos financieros antes de compartir. |

## Hallazgos priorizados de la revisión asistida por Codex

1. **Alta, distribución**. Un token integrado mediante dart-define es recuperable.
   Para las compilaciones de esta sesión se omiten claves privadas REST. En
   producción, delegar secretos privilegiados a un backend y revocar ante fuga.
   La firma debug del ejemplo Android debe sustituirse antes de una distribución.
2. **Media, privacidad**. Copiar una categoría personal puede exponer información
   fuera de la billetera. Se mantiene confirmación y bloqueo en modo privado.
   Revisar el historial del sistema al terminar la demostración.
3. **Media, fiabilidad**. La prueba con repositorios dobles no valida reglas
   desplegadas ni el inicio real en Firebase. Mantener pruebas de reglas aisladas
   y completar la comparación de consola con el titular del proyecto.

## Release

`flutter build apk --release --obfuscate --split-debug-info=build/symbols`

Comando documentado, sin ejecución de release. La ofuscación dificulta leer
nombres Dart y no cifra secretos, reglas ni tráfico. Conservar los símbolos
de cada versión y ABI en almacenamiento privado con acceso limitado y copia
de respaldo para flutter symbolize. Nunca publicar símbolos, firma ni claves.

## Protocolo original de revisión humana

El par debe anotar fecha, nombre, SHA y entorno. Debe ejecutar flutter analyze
y flutter test --concurrency=1, contrastar aislamiento de cuentas, privacidad,
manejo de credenciales y trazas de rendimiento. Para cada uno de tres hallazgos
registrará prioridad, archivo, reproducción, responsable y nueva verificación.
Los hallazgos técnicos anteriores pertenecen a la asistencia automatizada.

## Reto 3 · Auditoría local de secretos

Se usó Gitleaks 8.24.3 para Linux x64, obtenido de la distribución oficial
y verificado con la suma SHA-256 del archivo publicado. Usar un directorio
privado nuevo fuera de Git, con la herramienta en PATH. Los códigos 0 y 1
significan sin detecciones y con detecciones para revisión, respectivamente.
Otro código indica error de la herramienta. Ejecutar cada paso y revisar su salida.

```bash
out=$(mktemp -d ../revision-s09-XXXXXX)
git for-each-ref --format='%(refname)' refs/heads refs/remotes > "$out/refs.txt"
gitleaks git --log-opts=--all --redact=100 --report-format=json --report-path="$out/historia.json" .
gitleaks dir --redact=100 --report-format=json --report-path="$out/arbol.json" .
gitleaks git --staged --redact=100 --report-format=json --report-path="$out/indice.json" .
```

Se complementó con un verificador preventivo local de patrones de claves
privadas, tokens de proveedores, URL con contraseña, cabeceras y literales
durante las cuatro publicaciones. Se contrastaron hallazgos por tipo y archivo.
No se suprimieron reglas. La inspección cubre las referencias Git disponibles,
el contenido del proyecto y el diff preparado. No garantiza detectar secretos
fragmentados, formatos desconocidos ni objetos remotos ausentes del clon.

| Clasificación | Resultado y decisión |
| --- | --- |
| Credencial privada | No se identificó una credencial privada real en los hallazgos examinados. |
| Configuración pública | El historial produjo una alerta de clave cliente Google en lib/firebase_options.dart. La inspección de directorio encontró la misma configuración ahí, en la configuración nativa Android ignorada y en un artefacto local de Flutter. Se comprobó su coincidencia sin mostrar valores. |
| Datos de prueba | La entrada sintética de acceso en test/session09_test.dart activó el detector preventivo de literales. Solo se entrega al mock. |
| Falsos positivos | La configuración cliente sí coincide con el patrón de clave de Google. Clasificarla como secreto administrativo sería incorrecto. El dato simulado de autenticación sí es un falso positivo de credencial operativa. |

La configuración Firebase identifica un proyecto y requiere reglas, restricciones
de API, control de cuota y revisión del paquete Android y firma. El titular debe
comprobar estos controles antes de distribuir. Si se evidencia un secreto o uso
indebido, detener publicación, revocar o restringir en origen, sustituir,
comprobar el rechazo anterior y revisar auditoría. No incluir el valor en
incidencias. Reescribir historial requiere coordinación y autorización específica.
Durante la auditoría inicial se conservaron las claves y la configuración de producción.

## Actualización de evidencias y revisión independiente

El perfilado Android físico ya dispone de dos trazas y capturas alternativas
[analizadas en el informe](informe_rendimiento.md). Se omitió 04_devtools.png
por exponer el token de conexión de VM Service. Las trazas se mantienen privadas.

La revisión independiente del 27/12 confirmó R-01 a R-03. Los tres riesgos iniciales de Codex se mantienen diferenciados de esos hallazgos. El autor validó las correcciones mediante pruebas de regresión y decidió prescindir de una segunda revisión independiente. Se conserva el informe inicial de la revisora. La declaración personal de IA corresponde al estudiante.

### Inspección manual del titular · Firebase

La copia de consola coincide byte a byte con las reglas anteriores al cierre (SHA-256 `9865dcae40c0d5416749443d7082cee63c1e5ee1ff21a0c72afbfef2c685253c`). Según las evidencias del titular, está habilitado correo y contraseña y se registró Android con paquete pe.edu.unsaac.wallet_unsaac. No se observaron huellas SHA-1 ni SHA-256 en Firebase. La clave Android admite 25 API sin restricción de aplicación. De las 12 cuotas y límites de Identity Toolkit mostrados, ninguno superaba el 90 % en el valor actual ni en los siete días visibles. El alcance excluye una auditoría completa de IAM y de otras claves. Evaluar restricciones de paquete, firma y API en un entorno de prueba antes de cualquier cambio autorizado.

### R-03 · Corregido localmente, probado en emulador y desplegado en producción

La autenticación y el perfil utilizan Firebase Auth. El repositorio usa users/{uid} como ruta hacia transactions. La revisión de código, scripts, pruebas y documentación no identificó un consumidor de campos del documento padre. Se rechazan incluso lecturas y escrituras del propietario sobre el padre. Las transacciones conservan aislamiento, auditoría, borrado lógico y restauración. El cotejo cubre la versión publicada por el autor. La compatibilidad de clientes externos queda fuera de esta comprobación.

### Respaldo Android

El manifiesto principal omite allowBackup y reglas explícitas de extracción. Se usan preferencias de tema y caché meteorológica, además de la posible persistencia del SDK Firestore y la sesión de autenticación. No se verificó qué incluye el sistema en cada transporte. Tratar bases, archivos y preferencias como sensibles. Evaluar exclusión de cachés financieras y sesión tanto en nube como en transferencia entre equipos, permitiendo únicamente preferencias inocuas tras probar reinstalación, migración y recuperación. Excluir datos puede perder cambios locales pendientes y exigir autenticarse de nuevo. Se conserva el manifiesto actual.

### Verificación local de reglas

Se ejecutaron 23 pruebas con el emulador local demo, incluidas las 12 existentes. Los 11 casos adicionales cubren el padre, la operación permitida en la subcolección, monto cero o superior a un millón, título de 121 caracteres, categoría de 61 y autor o marcas de auditoría falsificadas. Todos pasaron. El emulador se detuvo al concluir.

La política de respaldo es una recomendación derivada de la inspección local. Las capturas de consola corresponden a una fecha y una clave concretas. El cotejo queda limitado a la copia facilitada, sin nueva consulta administrativa.

### Cotejo del despliegue de R-03

El registro privado confirma que Firebase CLI compiló y publicó las reglas de Firestore y terminó con `Deploy complete!`. La captura 08 acredita el código de salida 0. La captura 09 muestra la regla que deniega el acceso al documento padre. La única diferencia respecto de la copia anterior es la sustitución de `if owns(uid)` por `if false` para leer, crear y actualizar ese documento. El borrado ya estaba denegado. Las reglas de la subcolección permanecen idénticas.

La comparación textual y byte a byte de la copia corregida de producción con `firestore.rules` confirmó la coincidencia que muestra la captura 10. Ambos archivos tienen SHA-256 `b3f1fb8617f73e797adcd8a1e263964e067c6019c5b6e098617e1fcc1fed2515`.

La captura 11 muestra el Panel para todos los movimientos de todo el período tras el despliegue. El autor confirmó los importes y los 11 movimientos sin errores de permisos visibles. No realizó escrituras durante esta inspección. La pantalla pudo usar datos en caché. Por tanto, la inspección no acredita una lectura nueva del servidor ni valida escrituras en producción. Los casos de autorización y rechazo se probaron en el emulador.
