# Seguridad y revisión D5 · Sesión 09

Alcance: inspección estática local de reglas, aplicación y archivos Git.
No se hizo lectura administrativa del proyecto activo ni despliegue. Pendiente
comparar en la consola autorizada el conjunto de reglas activo con firestore.rules.

| Control | Evidencia y acción |
| --- | --- |
| Aislamiento | owns(uid) exige sesión y coincidencia con la ruta. Transacciones con campos permitidos, monto numérico positivo acotado, tipo y fecha validados. Auditoría y restauración restringidas. Se deniega el borrado físico. |
| Perfil | El propietario puede escribir su documento de usuario. Revisar el esquema de campos del perfil antes de confiar en atributos de autorización. |
| Configuración | firebase_options.dart identifica la app Android. La clave cliente Firebase es configuración pública del SDK. Restricciones efectivas de API y de paquete/firma pendientes de comprobación en consola. .gitignore excluye configuración nativa, cuentas de servicio y firma privada. |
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

## Revisión humana pendiente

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
No se rotaron claves ni se alteró producción.
