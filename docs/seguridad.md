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
