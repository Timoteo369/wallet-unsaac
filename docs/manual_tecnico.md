# Manual técnico · E4 Android 10.0.0+10

## Instalación reproducible

Partir de una copia de sesion-10-cierre. Requisitos locales verificados en Arch Linux con 7,4 GiB de RAM, SDK Android 36, Flutter 3.50.1, Dart 3.14.0, Android Studio y JBR. Utilizar el lock del proyecto. Desde la raíz:

```bash
export JAVA_HOME=/opt/android-studio/jbr
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$JAVA_HOME/bin:$PATH"
flutter doctor -v
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --concurrency=1 --coverage --reporter expanded
npm ci --prefix rules-tests
JAVA_TOOL_OPTIONS=-Xmx768m firebase emulators:exec --only firestore --project demo-wallet-unsaac-s5-rules 'npm --prefix rules-tests test'
```

Si faltan gradlew y el JAR, reconstruirlos antes de compilar en el clon nuevo siguiendo el paso de preparación de [.github/workflows/android.yml](../.github/workflows/android.yml). Usar Gradle de arranque instalado en PATH y un directorio temporal vacío. No sustituir un wrapper local existente. Resolver primero la suite de anfitrión, después Firestore y luego Gradle. Detener Gradle con `(cd android && ./gradlew --stop)`. Si falla el registro de IntegrationTestPlugin para release, permitir a flutter build resolver dependencias de la variante antes de compilar. No ejecutar flutter clean como primer paso.

### Wrapper de Android en un repositorio recién clonado

En una copia nueva cuando ambos componentes falten, instalar la herramienta Gradle desde una fuente del sistema autorizada y ejecutar desde la raíz:

```bash
set -eu
test ! -e android/gradlew
test ! -e android/gradle/wrapper/gradle-wrapper.jar
ORIGEN="$PWD"
ENVOLTORIO=$(mktemp -d)
(
  cd "$ENVOLTORIO"
  touch settings.gradle
  gradle --no-daemon wrapper --gradle-version 9.5.0
  cp gradlew "$ORIGEN/android/"
  cp gradle/wrapper/gradle-wrapper.jar "$ORIGEN/android/gradle/wrapper/"
)
chmod u+x android/gradlew
```

En un clon parcial auditar el wrapper antes de recuperar solo los elementos ausentes. El entorno nuevo también requiere ANDROID_HOME correcto y licencias del SDK aceptadas por el titular. El complemento Google Services se aplica al solicitar tareas prod. Las compilaciones genéricas de todas las variantes no forman parte de la receta de entrega.

## Recorrido de una operación

- `lib/main.dart` recupera tema y valida la pareja de configuración. `lib/app.dart` elige implementaciones de autenticación y billetera en la raíz, conserva BLoC y enlaza rutas con el cambio de sesión.
- `lib/core` agrupa configuración, temas y utilidades. `lib/features/auth` separa identidad y sesión. `lib/features/wallet` contiene entidades, contratos, mapeo, repositorios y presentaciones. `dashboard` agrega valores en céntimos. Los servicios externos disponen de estados independientes.
- Una edición emite MovementUpdated. MovementsBloc superpone el cambio al último resumen confirmado. Al rechazar una escritura se retira la edición correspondiente, se conserva la información válida y se anuncia el fallo. La generación de sesión permite descartar respuestas tardías. Los selectores de interfaz actualizan Billetera y Panel. El estado de una tarjeta REST se conserva fuera de las filas de construcción diferida.
- En Android PROD, Firebase Auth establece el UID. FirestoreWalletRepository selecciona el flujo de transactions del usuario. Las reglas en firestore.rules exigen coincidencia con la ruta, importe positivo acotado y auditoría. Una restauración restringe los campos modificables. El padre users/{uid} está bloqueado. Los repositorios locales no necesitan esos permisos.
- Open-Meteo recibe coordenadas fijas de Cusco y se utiliza caché local. Frankfurter devuelve referencia USD/PEN. Ambos pueden fallar independientemente de Firestore. El token opcional de GitHub debe omitirse de compilaciones distribuidas. Consultar [privacidad y datos](publicacion.md).

## Construcción y firma

Consultar [variantes y comandos reproducibles](entornos.md) y [CI](ci.md). Para una distribución del titular usar el keystore autorizado en android/keystore y android/key.properties con permisos 600. Tomar android/key.properties.example como referencia de nombres. Verificar exclusión con `git check-ignore android/key.properties android/keystore/wallet-unsaac.jks android/app/google-services.json`. El parámetro APP_ENV selecciona comportamiento y es público. Las claves privadas permanecen en la máquina de firma. Al cambiar una versión de Play debe incrementarse el código y conservarse la identidad de firma. Los builds de esta práctica no consumieron un código en la tienda.

```bash
export PRIVADO=$(mktemp -d ../evidencias_sesion_10/cierre/revision-XXXXXXXX)
AAB=build/app/outputs/bundle/prodRelease/app-prod-release.aab
java -jar "$BUNDLETOOL" validate --bundle="$AAB"
java -jar "$BUNDLETOOL" dump manifest --bundle="$AAB" --module=base > "$PRIVADO/manifest.xml"
jarsigner -verify "$AAB"
keytool -printcert -jarfile "$AAB"
"$HOME/Android/Sdk/build-tools/36.0.0/apksigner" verify --print-certs build/app/outputs/flutter-apk/app-prod-release.apk
sha256sum "$AAB"
```

BUNDLETOOL apunta al JAR oficial indicado en publicación. Verificar en privado la huella del certificado frente al alias de distribución con keytool -list -v, introduciendo la contraseña en el diálogo. Una verificación JAR exitosa por sí sola no establece identidad. Comparar también package, versionCode, versionName y SDK objetivo. Ante conflicto de firma, detener la actualización. Para interpretar un fallo ofuscado utilizar `flutter symbolize -i "$PRIVADO/pila.txt" -d "$PRIVADO/10.0.0+10/app.android-arm64.symbols"` con la arquitectura y los símbolos del build exacto. Restringir acceso a la pila y al informe de salida.

## Diagnóstico y límites

Si la aplicación bloquea el inicio revisar APP_ENV y el nombre de variante. Si PROD no compila, confirmar el archivo privado, el proyecto y el cliente Android correspondiente. Si se deniega una operación, contrastar el UID y el esquema con los casos del proyecto demo antes de modificar permisos. La autorización del cliente no reemplaza la seguridad del servidor. La suite sintética y la comprobación visual anterior tienen alcances distintos. Ver [seguridad](seguridad.md), [cobertura](cobertura.md) y [perfilado](informe_rendimiento.md). Los símbolos de builds locales, los perfiles y las capturas se mantienen fuera de Git. Pendientes el respaldo cifrado del titular y la auditoría de las transferencias Android.
## Defensa individual · ensayo del paso 13

| Pregunta | Demostración y argumento |
|---|---|
| ¿Por qué esta arquitectura? | Contrastar la inyección de InMemoryWalletRepository y FirestoreWalletRepository en app.dart. Ambos satisfacen el mismo contrato y permiten cambiar de persistencia manteniendo los eventos de interfaz. El coste está en el mapeo y en sostener contratos coherentes. |
| ¿Cómo se protege cada colección? | Seguir el UID de la sesión hasta la ruta, explicar owns, los campos permitidos, las marcas de servidor y el rechazo de lecturas ajenas. Mostrar una aserción negativa del emulador demo. |
| ¿Por qué BLoC frente a setState? | El resumen se comparte entre Billetera y Panel. Una edición retrasada y un cambio de cuenta sobreviven al ciclo del widget. Abrir test/revision_cierre_test.dart y explicar la reversión. Reservar setState para una interacción local como el bloqueo de restauración. |
| ¿Qué prueba cubre red? | Abrir test/weather_repository_test.dart y buscar timeout. Identificar el fallo tipado y explicar la conservación del dato previo y el reintento. La prueba simula transporte y no acredita disponibilidad del servidor. |
| ¿Cómo se firmó? | Mostrar el bloque release de Gradle sin propiedades reales. Explicar JKS, certificado de carga, validación de bundletool y coincidencia del APK con la clave local. Comparar con la firma temporal de Actions. |
| ¿Qué datos declararías? | Separar identidad, movimientos remitidos a Firestore, IP en consultas REST y preferencias locales. Distinguir clima de ciudad fija y geolocalización. Mencionar eliminación, copias y respuesta pendiente de los proveedores. |
| ¿Qué mejorarías? | Proponer eliminación verificable de cuenta con tratamiento de datos asociados, prueba en equipo físico de ambos paquetes y comparación de cuadros con un recorrido sintético idéntico antes de trasladar trabajo a otro isolate. |

Cada estudiante debe abrir un archivo elegido por el docente, explicar sus entradas y salidas, justificar una decisión, predecir un fallo y localizar la prueba que lo detecta. Señalar con honestidad qué tareas ejecutó personalmente y cuáles fueron asistidas.

### Inventario de comprobación local

| Compilación release | Bytes | ¿Cómo se comprobó? |
|---|---:|---|
| AAB adicional previo a variantes | 54 490 121 | Se comprobó la huella original y se reutilizó el bundle |
| Universal del taller | 53 953 095 | APK extraído y cotejado con certificado de carga |
| DEV final | 57 692 020 | Paquete con sufijo, etiqueta DEV, recursos, bibliotecas nativas y firma |
| PROD final | 57 694 552 | Identificador histórico, proveedor de Firebase y certificado |
| AAB PROD ofuscado | 54 499 483 | Manifest, estructura, tres símbolos privados y firma coincidente |
| Universal PROD | 53 953 095 | Generación de APKS y verificación con apksigner |

El APK de la variante y el universal generado desde el bundle son alternativas con diferente composición. Verificar la huella antes de moverlos. El build de aplicación se ejecutó en secuencia durante el reto 3. Este cierre reutilizó sus paquetes porque el cambio posterior se limitó a documentación. La corrida final con cobertura fue de 2 min 11 s, con análisis sin incidencias y las reglas ejecutadas bajo proyecto demo. La suite de escritorio no acredita el funcionamiento visual de las dos variantes.
