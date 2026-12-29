# Reto 3 · Variantes Android

| Flavor | Nombre en Android | ID de paquete | Sesión y movimientos |
|---|---|---|---|
| dev | Wallet UNSAAC DEV | pe.edu.unsaac.wallet_unsaac.dev | InMemoryAuthRepository e InMemoryWalletRepository con ejemplos sintéticos |
| prod | Wallet UNSAAC | pe.edu.unsaac.wallet_unsaac | Firebase Auth y Cloud Firestore del titular |

El sufijo crea un espacio de preferencias distinto. Android muestra DEV en el lanzador. No se ha verificado la coexistencia visual. La variante DEV no aplica Google Services ni inicia automáticamente FirebaseInitProvider. El arranque compara appFlavor con APP_ENV y devuelve estado local antes de llamar a Firebase en DEV. PROD valida el proyecto en Gradle y al iniciar el SDK desde los recursos nativos. Ante error de inicio se detiene el acceso a la billetera. Compilar siempre por variante explícita y desde el directorio raíz.

```bash
flutter pub get
flutter build apk --release --flavor dev --dart-define=APP_ENV=dev
flutter build apk --release --flavor prod --dart-define=APP_ENV=prod
export PRIVADO=$(mktemp -d ../evidencias_sesion_10/reto_3/prod-XXXXXXXX)
flutter build appbundle --release --flavor prod --dart-define=APP_ENV=prod --obfuscate --split-debug-info="$PRIVADO/10.0.0+10"
```

El APK release local requiere key.properties y almacén privado. Para DEV se puede usar `flutter run --flavor dev --dart-define=APP_ENV=dev` sobre un dispositivo de práctica autorizado. Para PROD se requiere el archivo autorizado android/app/google-services.json. El arranque Android emplea recursos generados, por lo que el archivo histórico de opciones Dart no selecciona el entorno. Mantener la ruta original de la actividad en el namespace Android. La sesión local permite registrar una identidad ficticia en memoria. Al reiniciar se pierden sus cambios. La sesión local no simula la persistencia remota ni el aislamiento multiusuario real de Firestore. Las API REST públicas siguen siendo externas.

Configuración opcional para las consultas de clima con URL de servicio público, por ejemplo `--dart-define=OPEN_METEO_BASE_URL=https://api.open-meteo.com`. Omitir secretos. El paquete y APP_ENV se verifican antes del acceso a repositorios. Para comprobar rechazo en una copia de práctica iniciar DEV con APP_ENV=prod y esperar el aviso de configuración inválida.

## Alternativa futura con Firebase DEV

Solicitar autorización y un proyecto de pruebas separado. Registrar el paquete con sufijo dev, establecer proveedores de demostración, replicar reglas auditadas en el entorno aislado y probarlas primero en demo. Para habilitarlo será necesario cambiar explícitamente la selección de plugin, recursos por variante, manifiesto e inicializador con lista de proyectos permitidos y pruebas negativas de identidad cruzada. Retirar antes cualquier configuración raíz que pudiera heredarse en el proyecto de pruebas. Mientras tanto DEV usa exclusivamente memoria para la billetera.

### Definiciones de compilación de bajo privilegio

Ejemplo de variante DEV con los parámetros públicos de clima:

```bash
flutter build apk --release --flavor dev --dart-define=APP_ENV=dev \
  --dart-define=OPEN_METEO_BASE_URL=https://api.open-meteo.com \
  --dart-define=OPEN_METEO_API_KEY=
```

La API pública se consulta sin clave. El parámetro vacío documenta la ausencia de clave. El código lee la configuración en ApiConfig. La consulta de GitHub requiere autorización adicional y puede mantenerse deshabilitada. Nunca enviar credenciales de sesión, claves de firma ni tokens compartidos en defines. Cualquier cambio de URL de servicio requiere revisar el destino y el manejo de datos antes de compilar. Mantener por separado los comandos de distribución PROD.

### Control del artefacto

Comparar `aapt2 dump badging` en cada APK con la tabla. Verificar que DEV carece del proveedor de inicio automático de Firebase y del identificador del proyecto en los recursos y ejecutables. En PROD comprobar proveedor y paquete base. Los casos de test/environment_test.dart cubren ambos identificadores, las combinaciones cruzadas y las definiciones ausentes o desconocidas. La variable de entorno WALLET_CI impide solicitar PROD desde el runner. La constatación de coexistencia en un dispositivo y de separación visual sigue en manos del estudiante.

**Contraste técnico de las variantes.** Los dos APK Android locales de versión 10.0.0+10 se verificaron por paquete, etiqueta, API 36 y certificado contra el universal del taller. Se contrastaron los manifiestos y la presencia del identificador Firebase en recursos y código compilado. El primer APK DEV conservaba el identificador en una comprobación de Dart. Se condicionó la constante en compilación y se separaron las evidencias de los dos intentos. Se verificaron el AAB PROD, la firma, el manifiesto, el universal y los símbolos privados. El análisis y 348 casos se ejecutaron sin incidencias tras el ajuste.
